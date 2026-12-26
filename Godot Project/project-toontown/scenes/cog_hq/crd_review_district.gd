extends RefCounted

## The rules of the Chief Research Director's last round, Peer Review. Online the
## district owns this. Offline the room ticks the same script for itself.
## A color is the sum of its paints: 1 red, 2 yellow, 4 blue. A flask that matches
## the shield cracks it. Enough cracks break it, and for a few seconds any flask
## hurts the boss. Then the shield comes back in another color.

const MAX_HP := 600
const DIZZY := 12.0
## How far out the shield stands, for the gadget to run into.
const SHIELD := 14.5
const PADS := 12
## What one flask does while the shield is down, by how many Toons are playing.
const _HURTS: Array[int] = [30, 22, 18, 15, 13, 11, 10, 9]
const _PLAIN: Array[int] = [1, 2, 4]
const _MIXED: Array[int] = [3, 5, 6]
const _FIRST_ATTACK := 7.0
const _PAUSE := 9.0
const _HASTE := 6.8
## The shortest time between one Toon's flasks.
const _THROW_GAP := 0.5
const _REACH := 19.0
const _LEASH := 30.0
## The gadget leaves the hand and lands this long after its move starts.
const _TOY_LANDS := 3.3
const _TOY_LIFE := 9.0
## It winds up where it lands first, so nobody is caught before they can run.
const _TOY_WIND := 1.2
const _TOY_SPEED := 14.0
const _TOY_OUT := 21.0
const _ERASED_AT := 2.2
const _ERASED_FOR := 8.0

var active := false
var dirty := false
## Offline there is no card to read, so the room says where its Toon is.
var spot := Vector3.ZERO

var _hp := MAX_HP
var _over := false
var _count := 1
var _color := 1
var _cracks := 0
var _need := 3
var _up := true
var _dizzy := 0.0
var _clock := 0.0
var _told := 0.0
var _attack_left := 0.0
var _event: Dictionary = {}
var _last := ""
var _turns: Array[int] = []
var _stand := Vector3.ZERO
var _toy: Dictionary = {}
var _toy_wait := -1.0
var _pop: Dictionary = {}
var _erase_wait := -1.0
var _erased := -1
var _erased_left := 0.0
var _splash: Dictionary = {}
var _thrown: Dictionary = {}


func running() -> bool:
	return active


func take_dirty() -> bool:
	var was := dirty
	dirty = false
	return was


func begin(count: int) -> void:
	active = true
	dirty = true
	_count = maxi(count, 1)
	_attack_left = _FIRST_ATTACK
	_raise()


func half() -> bool:
	return _hp * 2 <= MAX_HP


func tick(delta: float, peers: Array) -> void:
	if not active or _over:
		return
	_clock += delta
	_told += delta
	if _told > 4.0:
		_told = 0.0
		dirty = true
	if not peers.is_empty():
		_count = peers.size()
	_run_toy(delta, peers)
	_run_eraser(delta)
	if not _up:
		_dizzy -= delta
		if _dizzy <= 0.0:
			_raise()
			_attack_left = 4.5
		return
	_attack_left -= delta
	if _attack_left <= 0.0:
		_attack_left = _HASTE if half() else _PAUSE
		_attack(peers)


## A flask has burst on the boss.
func splash(peer: int, color: int) -> void:
	if not active or _over or color < 1 or color > 7 or _clock - float(_thrown.get(peer, -9.0)) < _THROW_GAP:
		return
	_thrown[peer] = _clock
	var what := "fizz"
	var amount := 0
	if not _up:
		what = "hurt"
		amount = _HURTS[clampi(_count, 1, _HURTS.size()) - 1]
		if _MIXED.has(color):
			amount = roundi(float(amount) * 1.5)
		_hp = maxi(_hp - amount, 0)
	elif color == _color:
		what = "crack"
	_splash = {"seq": int(_splash.get("seq", 0)) + 1, "peer": peer, "color": color, "what": what, "amount": amount}
	if what == "crack":
		_crack()
	if _hp <= 0:
		_over = true
		_toy = {}
		_erased = -1
	dirty = true


func snapshot() -> Dictionary:
	return {
		"round": "review", "live": active, "over": _over, "hp": _hp, "max": MAX_HP, "half": half(),
		"color": _color, "cracks": _cracks, "need": _need, "up": _up, "dizzy": _dizzy,
		"event": _event, "toy": _toy, "pop": _pop, "erased": _erased, "splash": _splash,
	}


## Bigger groups have to land more of them.
func _raise() -> void:
	var picks: Array[int] = (_MIXED if half() else _PLAIN).filter(func(color: int) -> bool: return color != _color)
	_color = picks[randi() % picks.size()]
	_cracks = 0
	_need = 3 if _count < 2 else mini(_count + 2, 8)
	_up = true
	_dizzy = 0.0
	dirty = true


func _crack() -> void:
	_cracks += 1
	if _cracks < _need:
		return
	_up = false
	_dizzy = DIZZY
	_toy = {}
	_toy_wait = -1.0
	_erase_wait = -1.0
	_erased = -1


# The boss's side of it


func _attack(peers: Array) -> void:
	for peer: int in peers:
		if not _turns.has(peer):
			_turns.insert(randi() % (_turns.size() + 1), peer)
	_turns = _turns.filter(func(peer: int) -> bool: return peers.has(peer))
	if _turns.is_empty():
		return
	var picks: Array[String] = ["sweep", "shock"]
	if _toy.is_empty() and _toy_wait < 0.0:
		picks.append("gadget")
	if half() and _erased < 0:
		picks.append("erase")
	picks.erase(_last)
	_last = picks[randi() % picks.size()]
	var target: int = _turns.pop_front()
	_turns.append(target)
	var at := _where(target)
	var row := {"seq": int(_event.get("seq", 0)) + 1, "kind": _last, "target": target, "at": [at.x, at.z]}
	match _last:
		"sweep":
			_stand = at.normalized() * clampf(at.length() - _REACH, 0.0, _LEASH)
		"shock":
			row["pads"] = _pick_pads(peers)
		"gadget":
			var way := at - _stand
			way = way.normalized() if way.length() > 0.5 else Vector3.BACK
			var land := _stand + way * _TOY_OUT
			row["land"] = [land.x, land.z]
			_toy_wait = _TOY_LANDS
		"erase":
			row["tap"] = randi() % 3
			_erase_wait = _ERASED_AT
	row["stand"] = [_stand.x, _stand.z]
	_event = row
	dirty = true


func _where(peer: int) -> Vector3:
	var at := spot
	if ToonNet.networked():
		var card := ToonNet.latest("toon:%d" % peer)
		at = Vector3(float(card.get("x", 0.0)), 0.0, float(card.get("z", 0.0)))
	at.y = 0.0
	return at


## Where a tile lies, in Godot's axes.
static func pad_spot(index: int) -> Vector3:
	var angle := deg_to_rad(15.0 + 30.0 * float(index))
	return Vector3(cos(angle), 0.0, -sin(angle)) * 42.0


## The tile nearest each Toon, then others by chance.
func _pick_pads(peers: Array) -> Array:
	var most := 7 if half() else 5
	var picked: Array = []
	for peer: int in peers:
		var at := _where(peer)
		var best := 0
		for index: int in PADS:
			if pad_spot(index).distance_to(at) < pad_spot(best).distance_to(at):
				best = index
		if not picked.has(best) and picked.size() < most:
			picked.append(best)
	while picked.size() < most:
		var index := randi() % PADS
		if not picked.has(index):
			picked.append(index)
	return picked


## A wind-up toy that runs at its Toon and pops. It cannot tell its own maker's
## shield from anything else in the way.
func _run_toy(delta: float, peers: Array) -> void:
	if _toy_wait >= 0.0:
		_toy_wait -= delta
		if _toy_wait < 0.0:
			var land: Array = _event.get("land", _toy.get("at", [0.0, 0.0]))
			_toy = {"x": float(land[0]), "z": float(land[1]), "left": _TOY_LIFE, "target": int(_event.get("target", 0)), "beat": 0.0}
			dirty = true
		return
	if _toy.is_empty():
		return
	var at := Vector3(_toy["x"], 0.0, _toy["z"])
	if not peers.has(int(_toy["target"])) and not peers.is_empty():
		_toy["target"] = int(peers[0])
	var goal := _where(int(_toy["target"]))
	if float(_toy["left"]) > _TOY_LIFE - _TOY_WIND:
		_toy["left"] = float(_toy["left"]) - delta
		return
	at = at.move_toward(goal, _TOY_SPEED * delta)
	_toy["x"] = at.x
	_toy["z"] = at.z
	_toy["left"] = float(_toy["left"]) - delta
	_toy["beat"] = float(_toy["beat"]) + delta
	if float(_toy["beat"]) > 0.12:
		_toy["beat"] = 0.0
		dirty = true
	var into := _up and at.distance_to(_stand) < SHIELD
	if not into and at.distance_to(goal) > 2.6 and float(_toy["left"]) > 0.0:
		return
	_pop = {"seq": int(_pop.get("seq", 0)) + 1, "x": at.x, "z": at.z, "shield": into}
	_toy = {}
	if into:
		_crack()
	dirty = true


func _run_eraser(delta: float) -> void:
	if _erase_wait >= 0.0:
		_erase_wait -= delta
		if _erase_wait < 0.0:
			_erased = int(_event.get("tap", 0))
			_erased_left = _ERASED_FOR
			dirty = true
	elif _erased >= 0:
		_erased_left -= delta
		if _erased_left <= 0.0:
			_erased = -1
			dirty = true
