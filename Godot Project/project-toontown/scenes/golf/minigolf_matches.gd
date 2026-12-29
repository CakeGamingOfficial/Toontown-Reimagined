class_name MiniGolf
extends Node

## The district runs the minigolf round. A client sends a tee, an aim, or a
## swing. The ball is rolled here once, and every toon plays that same path.
## Each hole opens with a flight over it. Then the toons take turns, one swing
## each, until everybody is in the cup or out of swings.
## GolfManagerAI allowed four toons on a kart. The kart rows are the 3, 6, and
## 9 hole courses.

const _CHANNEL := "minigolf"
## A cart is back for the next toons this long after it leaves.
const _AWAY := 12.0

var _karts: Array = []
var _matches: Array = []
var _rolling: Array = []
var _kicked: Dictionary = {}
var _seq := 1
var _since := 0.0


func _ready() -> void:
	for index in 9:
		_karts.append({
			"index": index,
			"course": int(index / 3),
			"wait": -1.0,
			"seats": [],
		})


func _physics_process(_delta: float) -> void:
	if _rolling.is_empty() or not ToonNet.is_authority():
		return
	var waiting: Array = []
	for item: Dictionary in _rolling:
		if not WorkerThreadPool.is_task_completed(int(item["task"])):
			waiting.append(item)
			continue
		WorkerThreadPool.wait_for_task_completion(int(item["task"]))
		var game: Dictionary = item["game"]
		# The toon may have left while the ball was being worked out.
		if _matches.has(game) and int(_player(game).get("peer", -1)) == int(item["peer"]):
			_hit(game, item["shot"], float(item["aim"]))
	_rolling = waiting


func _exit_tree() -> void:
	for item: Dictionary in _rolling:
		WorkerThreadPool.wait_for_task_completion(int(item["task"]))
	_rolling.clear()


func _process(delta: float) -> void:
	if not ToonNet.is_authority():
		return
	_tick(delta)
	_since += delta
	# With nobody golfing, a slow repeat is enough for players who just arrived.
	if _since >= (0.1 if _anyone() else 2.0):
		_since = 0.0
		_publish()


func _anyone() -> bool:
	if not _matches.is_empty() or not _kicked.is_empty():
		return true
	for kart in _karts:
		if not (kart["seats"] as Array).is_empty():
			return true
	return false


static func act(peer: int, kind: String, a: int, b: float, c: float) -> void:
	var golf := _bus()
	if golf == null:
		return
	golf._act(peer, kind, a, b, c)


static func drop_peer(peer: int) -> void:
	var golf := _bus()
	if golf == null:
		return
	golf._drop(peer)


static func mine() -> Dictionary:
	var av := ToonRoster.avatar_id()
	if av == 0:
		return {}
	var state := ToonNet.latest(_CHANNEL)
	for item in state.get("matches", []):
		if item is Dictionary and _has_av(item, av):
			return item
	return {}


## True for a moment after the course sends this toon home for standing still.
static func sent_home() -> bool:
	var gone: Array = ToonNet.latest(_CHANNEL).get("kicked", [])
	return gone.has(ToonRoster.avatar_id())


static func seated_kart() -> int:
	var av := ToonRoster.avatar_id()
	var state := ToonNet.latest(_CHANNEL)
	var karts: Array = state.get("karts", [])
	for index in karts.size():
		var kart: Dictionary = karts[index]
		if _has_av(kart, av):
			return index
	return -1


static func _has_av(row: Dictionary, av: int) -> bool:
	var ids: Array = row.get("avs", [])
	return ids.has(av)


static func _bus() -> MiniGolf:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("MiniGolfBus") as MiniGolf


func _act(peer: int, kind: String, a: int, b: float, c: float) -> void:
	var who := _who(peer)
	if int(who["av"]) == 0:
		return
	if kind == "join":
		_join(a, who)
	elif kind == "leave":
		_drop(peer)
	elif kind == "tee":
		_tee(peer, a)
	elif kind == "ready":
		_confirm(peer)
	elif kind == "aim":
		_aim(peer, b)
	elif kind == "swing":
		_swing(peer, b, c)
	elif kind == "fly":
		_skip_flight(peer)
	elif kind == "skip":
		_skip_hole(peer)
	_publish()
	_since = 0.0


func _tick(delta: float) -> void:
	for kart in _karts:
		var seats: Array = kart["seats"]
		if seats.is_empty():
			kart["wait"] = -1.0
			continue
		if _busy(int(kart["course"]), kart):
			continue
		if float(kart["wait"]) < 0.0:
			kart["wait"] = MiniGolfRules.COUNTDOWN
		kart["wait"] = float(kart["wait"]) - delta
		if float(kart["wait"]) <= 0.0:
			_launch(kart)
	var finished: Array = []
	for game in _matches:
		game["clock"] = float(game["clock"]) + delta
		game["timer"] = float(game["timer"]) - delta
		if float(game["timer"]) > 0.0:
			continue
		var phase := String(game["phase"])
		if phase == "fly":
			_open_tee(game)
		elif phase == "tee":
			_ready_player(game)
		elif phase == "aim":
			_miss_turn(game)
		elif phase == "roll":
			_land(game)
		elif phase == "rest":
			_advance(game)
		elif phase == "card":
			finished.append(game)
	for game in finished:
		_matches.erase(game)
	for av: int in _kicked.keys():
		_kicked[av] = float(_kicked[av]) - delta
		if float(_kicked[av]) <= 0.0:
			_kicked.erase(av)


func _join(kart_index: int, who: Dictionary) -> void:
	if kart_index < 0 or kart_index >= _karts.size():
		return
	if not _find_peer(int(who["peer"])).is_empty():
		return
	var kart: Dictionary = _karts[kart_index]
	if _kart_playing(kart_index):
		return
	var seats: Array = kart["seats"]
	if seats.size() >= MiniGolfRules.PLAYERS:
		return
	seats.append(who)
	if float(kart["wait"]) < 0.0:
		kart["wait"] = MiniGolfRules.COUNTDOWN


func _drop(peer: int) -> void:
	for kart in _karts:
		var seats: Array = kart["seats"]
		var kept: Array = []
		for seat in seats:
			if int(seat["peer"]) != peer:
				kept.append(seat)
		kart["seats"] = kept
	var gone: Array = []
	for game in _matches:
		var players: Array = game["players"]
		var next: Array = []
		var removed := -1
		for index in players.size():
			if int(players[index]["peer"]) == peer:
				removed = index
			else:
				next.append(players[index])
		if removed < 0:
			continue
		game["players"] = next
		if String(game["phase"]) != "card":
			(game["gone"] as Array).append({"name": players[removed]["name"], "scores": players[removed]["scores"]})
		if next.is_empty():
			gone.append(game)
			continue
		var phase := String(game["phase"])
		if phase == "fly":
			game["turn"] = 0
			_open_if_ready(game)
			continue
		if phase != "card" and removed == int(game["turn"]):
			# The toon at the ball left. The next one starts their own turn.
			game["turn"] = posmod(removed - 1, next.size())
			_advance(game)
			continue
		if int(game["turn"]) >= next.size():
			game["turn"] = 0
		elif removed < int(game["turn"]):
			game["turn"] = int(game["turn"]) - 1
	for game in gone:
		_matches.erase(game)


func _tee(peer: int, tee: int) -> void:
	var game := _current(peer)
	if game.is_empty() or String(game["phase"]) != "tee":
		return
	var player: Dictionary = _player(game)
	if int(player["peer"]) != peer:
		return
	var tees: Array = MiniGolfRules.hole(_hole_id(game))["tees"]
	_place_on_tee(game, player, posmod(tee, tees.size()))
	game["aim"] = _toward_cup(game)


func _confirm(peer: int) -> void:
	var game := _current(peer)
	if game.is_empty() or String(game["phase"]) != "tee":
		return
	if int(_player(game)["peer"]) != peer:
		return
	_ready_player(game)


func _aim(peer: int, aim: float) -> void:
	var game := _current(peer)
	if game.is_empty() or String(game["phase"]) != "aim":
		return
	if int(_player(game)["peer"]) != peer:
		return
	game["aim"] = aim


func _swing(peer: int, hold: float, aim: float) -> void:
	var game := _current(peer)
	if game.is_empty() or String(game["phase"]) != "aim":
		return
	if int(_player(game)["peer"]) != peer:
		return
	_queue_swing(game, hold, aim)


func _launch(kart: Dictionary) -> void:
	var seats: Array = kart["seats"]
	if seats.is_empty():
		return
	var course := int(kart["course"])
	var bag: Array = []
	for seat in seats:
		bag.append(seat.duplicate())
	kart["seats"] = []
	kart["wait"] = -1.0
	var holes: Array = MiniGolfRules.pick(course)
	var players: Array = []
	for seat in bag:
		players.append({
			"peer": int(seat["peer"]),
			"av": int(seat["av"]),
			"name": String(seat["name"]),
			"scores": [],
			"in": false,
			"tee": 1,
			"lie_x": 0.0,
			"lie_y": 0.0,
			"lie_z": 0.0,
			"aim_time": 0.0,
			"missed": 0,
			"flown": false,
		})
	var game := {
		"id": _seq,
		"kart": int(kart["index"]),
		"course": course,
		"holes": holes,
		"hole_i": 0,
		"phase": "tee",
		"timer": MiniGolfRules.TEE_TIME,
		"clock": 0.0,
		"turn": 0,
		"aim": 0.0,
		"shot": 0,
		"shot_time": 0.0,
		"path": [],
		"players": players,
		"gone": [],
		"note": "",
		"winner": "",
	}
	_seq += 1
	_start_hole(game)
	_matches.append(game)


func _start_hole(game: Dictionary) -> void:
	var hole_id := _hole_id(game)
	# Reading the hole takes a moment, so do it while the camera flies.
	MiniGolfRules.course_of(hole_id)
	MiniGolfRules.boxes(hole_id)
	var tees: Array = MiniGolfRules.hole(hole_id)["tees"]
	for player: Dictionary in game["players"]:
		var scores: Array = player["scores"]
		scores.append(0)
		player["in"] = false
		player["flown"] = false
		_place_on_tee(game, player, mini(1, tees.size() - 1))
	for player: Dictionary in game["gone"]:
		(player["scores"] as Array).append(0)
	game["turn"] = 0
	game["phase"] = "fly"
	game["timer"] = MiniGolfRules.flight_time(hole_id)
	game["path"] = []
	game["note"] = ""
	game["aim"] = _toward_cup(game)


func _place_on_tee(game: Dictionary, player: Dictionary, tee: int) -> void:
	var hole_id := _hole_id(game)
	var spot: Vector3 = (MiniGolfRules.hole(hole_id)["tees"] as Array)[tee]
	spot = MiniGolfRules.on_the_green(hole_id, spot)
	player["tee"] = tee
	player["lie_x"] = spot.x
	player["lie_y"] = spot.y
	player["lie_z"] = spot.z


func _skip_flight(peer: int) -> void:
	var game := _current(peer)
	if game.is_empty() or String(game["phase"]) != "fly":
		return
	for player: Dictionary in game["players"]:
		if int(player["peer"]) == peer:
			player["flown"] = true
	_open_if_ready(game)


## The flight ends early once everybody has asked to skip it.
func _open_if_ready(game: Dictionary) -> void:
	for player: Dictionary in game["players"]:
		if not bool(player["flown"]):
			return
	_open_tee(game)


func _open_tee(game: Dictionary) -> void:
	game["phase"] = "tee"
	game["timer"] = MiniGolfRules.TEE_TIME
	game["aim"] = _toward_cup(game)


func _ready_player(game: Dictionary) -> void:
	game["phase"] = "aim"
	game["timer"] = MiniGolfRules.AIM_TIME
	game["aim"] = _toward_cup(game)
	game["path"] = []


## Nobody swung before the clock ran out. It costs a swing the first time, and
## a toon who does it twice in a row is sent home so the others can play.
func _miss_turn(game: Dictionary) -> void:
	var player: Dictionary = _player(game)
	player["missed"] = int(player["missed"]) + 1
	player["aim_time"] = float(player["aim_time"]) + MiniGolfRules.AIM_TIME
	if int(player["missed"]) >= 2:
		_kicked[int(player["av"])] = 6.0
		_drop(int(player["peer"]))
		return
	var scores: Array = player["scores"]
	var hole_i := int(game["hole_i"])
	scores[hole_i] = int(scores[hole_i]) + 1
	_rest(game, "missed")


func _queue_swing(game: Dictionary, hold: float, aim: float) -> void:
	if String(game["phase"]) != "aim":
		return
	var player: Dictionary = _player(game)
	var aimed := MiniGolfRules.AIM_TIME - maxf(float(game["timer"]), 0.0)
	player["aim_time"] = float(player["aim_time"]) + maxf(aimed, 0.0)
	player["missed"] = 0
	game["phase"] = "roll"
	game["timer"] = 60.0
	game["aim"] = aim
	game["path"] = []
	var hole_id := _hole_id(game)
	var lie := Vector3(float(player["lie_x"]), float(player["lie_y"]), float(player["lie_z"]))
	# The ball leaves when the club reaches it, so a moving board has moved on.
	var when := float(game["clock"]) + MiniGolfRules.CONTACT
	var power := MiniGolfRules.power_from_hold(hold)
	MiniGolfRules.course_of(hole_id)
	MiniGolfRules.boxes(hole_id)
	var shot: Dictionary = {}
	var task := WorkerThreadPool.add_task(func() -> void: shot.merge(MiniGolfRules.roll(hole_id, lie, aim, power, when)))
	_rolling.append({"game": game, "peer": int(player["peer"]), "aim": aim, "shot": shot, "task": task})


func _hit(game: Dictionary, shot: Dictionary, aim: float) -> void:
	if shot.is_empty() or String(game["phase"]) != "roll":
		return
	var player: Dictionary = _player(game)
	var scores: Array = player["scores"]
	var hole_i := int(game["hole_i"])
	scores[hole_i] = int(scores[hole_i]) + 1
	player["in"] = bool(shot["in"])
	player["lie_x"] = float(shot["x"])
	player["lie_y"] = float(shot["y"])
	player["lie_z"] = float(shot["z"])
	game["aim"] = aim
	game["path"] = shot["path"]
	game["bumps"] = shot["bumps"]
	game["lost"] = bool(shot["oob"])
	game["drop_at"] = float(shot["drop_at"])
	game["shot_time"] = float(shot["time"])
	game["shot"] = int(game["shot"]) + 1
	game["timer"] = MiniGolfRules.CONTACT + float(shot["time"])


func _land(game: Dictionary) -> void:
	var player: Dictionary = _player(game)
	var strokes := int((player["scores"] as Array)[int(game["hole_i"])])
	var most := MiniGolfRules.max_swings(_hole_id(game))
	if bool(player["in"]):
		_rest(game, "in")
	elif strokes >= most:
		_rest(game, "out")
	elif bool(game.get("lost", false)):
		_rest(game, "lost")
	else:
		_rest(game, "")


## A moment for everybody to see how the shot went.
func _rest(game: Dictionary, note: String) -> void:
	var player: Dictionary = _player(game)
	if int((player["scores"] as Array)[int(game["hole_i"])]) >= MiniGolfRules.max_swings(_hole_id(game)):
		player["in"] = true
	game["note"] = note
	game["path"] = []
	game["phase"] = "rest"
	game["timer"] = 3.5 if bool(player["in"]) or note == "missed" else 1.2


func _advance(game: Dictionary) -> void:
	var players: Array = game["players"]
	if players.is_empty():
		_matches.erase(game)
		return
	game["note"] = ""
	game["path"] = []
	var start := int(game["turn"])
	for step in players.size():
		var index := (start + 1 + step) % players.size()
		if bool(players[index]["in"]):
			continue
		game["turn"] = index
		var scores: Array = players[index]["scores"]
		if int(scores[int(game["hole_i"])]) <= 0:
			_open_tee(game)
		else:
			_ready_player(game)
		return
	_next_hole(game)


func _next_hole(game: Dictionary) -> void:
	if int(game["hole_i"]) + 1 < (game["holes"] as Array).size():
		game["hole_i"] = int(game["hole_i"]) + 1
		_start_hole(game)
		return
	game["phase"] = "card"
	game["timer"] = MiniGolfRules.CARD_TIME
	game["ranks"] = _ranks(game)
	game["winner"] = String((game["players"] as Array)[int((game["ranks"] as Array)[0])]["name"])
	game["ended"] = float(game["clock"])
	game["path"] = []


func _skip_hole(peer: int) -> void:
	var game := _current(peer)
	if not game.is_empty():
		_next_hole(game)


## Fewest swings first. The toon who aimed for less time wins a tie.
func _ranks(game: Dictionary) -> Array:
	var players: Array = game["players"]
	var order: Array = range(players.size())
	order.sort_custom(func(one: int, two: int) -> bool:
		var first := _total(players[one])
		var second := _total(players[two])
		if first != second:
			return first < second
		return float(players[one]["aim_time"]) < float(players[two]["aim_time"]))
	return order


func _total(player: Dictionary) -> int:
	var sum := 0
	for score: int in player["scores"]:
		sum += score
	return sum


func _toward_cup(game: Dictionary) -> float:
	var player: Dictionary = _player(game)
	var info := MiniGolfRules.hole(_hole_id(game))
	var cup: Vector3 = info["cup"]
	var aim := Vector2(cup.x - float(player["lie_x"]), cup.z - float(player["lie_z"]))
	if aim.length_squared() < 0.0001:
		return float(game.get("aim", 0.0))
	return aim.angle()


func _hole_id(game: Dictionary) -> int:
	var holes: Array = game["holes"]
	return int(holes[int(game["hole_i"])])


func _player(game: Dictionary) -> Dictionary:
	var players: Array = game["players"]
	if players.is_empty():
		return {}
	return players[clampi(int(game["turn"]), 0, players.size() - 1)]


func _current(peer: int) -> Dictionary:
	for game in _matches:
		if String(game["phase"]) == "card":
			continue
		var players: Array = game["players"]
		for player in players:
			if int(player["peer"]) == peer:
				return game
	return {}


func _find_peer(peer: int) -> Dictionary:
	for kart in _karts:
		for seat in kart["seats"]:
			if int(seat["peer"]) == peer:
				return seat
	if not _current(peer).is_empty():
		return {"peer": peer}
	return {}


func _kart_playing(kart_index: int) -> bool:
	for game in _matches:
		if int(game["kart"]) == kart_index and float(game["clock"]) < _AWAY:
			return true
	return false


func _busy(_course: int, kart: Dictionary) -> bool:
	return _kart_playing(int(kart["index"]))


func _who(peer: int) -> Dictionary:
	var state := ToonNet.latest("toon:%d" % peer)
	var av := int(state.get("av", 0))
	var toon_name := String(state.get("name", "")).strip_edges()
	if av == 0 and peer == ToonNet.peer_id():
		av = ToonRoster.avatar_id()
		var style := ToonRoster.selected_style()
		if style != null:
			toon_name = style.display_name()
	if toon_name == "":
		toon_name = "Toon"
	return {"peer": peer, "av": av, "name": toon_name}


func _publish() -> void:
	ToonNet.publish(_CHANNEL, _export())


func _export() -> Dictionary:
	var karts: Array = []
	for kart in _karts:
		var avs: Array = []
		var names: Array = []
		for seat in kart["seats"]:
			avs.append(int(seat["av"]))
			names.append(String(seat["name"]))
		karts.append({
			"course": int(kart["course"]),
			"wait": float(kart["wait"]),
			"avs": avs,
			"names": names,
		})
	var matches: Array = []
	for game in _matches:
		var avs: Array = []
		var peers: Array = []
		var names: Array = []
		var scores: Array = []
		var aims: Array = []
		var ins: Array = []
		var flown: Array = []
		var lies: Array = []
		for player in game["players"]:
			avs.append(int(player["av"]))
			peers.append(int(player["peer"]))
			names.append(String(player["name"]))
			scores.append(player["scores"])
			aims.append(float(player.get("aim_time", 0.0)))
			ins.append(bool(player["in"]))
			flown.append(bool(player["flown"]))
			lies.append(float(player["lie_x"]))
			lies.append(float(player["lie_y"]))
			lies.append(float(player["lie_z"]))
		var player: Dictionary = _player(game)
		matches.append({
			"id": int(game["id"]),
			"course": int(game["course"]),
			"hole_i": int(game["hole_i"]),
			"hole_n": (game["holes"] as Array).size(),
			"hole": _hole_id(game),
			"holes": game["holes"],
			"phase": String(game["phase"]),
			"timer": maxf(float(game["timer"]), 0.0),
			"clock": float(game["clock"]),
			"turn": int(game["turn"]),
			"aim": float(game["aim"]),
			"tee": int(player.get("tee", 1)),
			"shot": int(game["shot"]),
			"shot_time": float(game["shot_time"]),
			"path": game["path"],
			"bumps": game.get("bumps", []),
			"drop_at": float(game.get("drop_at", -1.0)),
			"note": String(game["note"]),
			"flown": flown,
			"gone": game["gone"],
			"ranks": game.get("ranks", []),
			"avs": avs,
			"peers": peers,
			"names": names,
			"scores": scores,
			"aims": aims,
			"ins": ins,
			"lies": lies,
			"winner": String(game["winner"]),
			"ended": float(game.get("ended", 0.0)),
		})
	return {"karts": karts, "matches": matches, "kicked": _kicked.keys()}
