class_name MiniGolf
extends Node

## The district runs the minigolf round. A client sends a tee, an aim, or a
## swing. The ball is worked out here once, on another thread, and every toon
## plays that same recording. GolfManagerAI allowed four toons on a kart. The
## kart rows are the 3, 6, and 9 hole courses.
##
## As in DistributedGolfHoleAI, the turn passes to the next golfer after every
## stroke, and a golfer who leaves stays on the score card in gray.

const _CHANNEL := "minigolf"
## Each match's latest recording goes out once, on its own channel.
const _SHOTS := "minigolf_shot:%d"
## How long the course waits for a golfer who is still loading.
const _LOAD_TIME := 20.0
## The big red words and the pause after them.
const _SUNK_TIME := 4.0
const _SETTLE := 0.25
## What goes out about each golfer, and what it is called in the match.
const _COLUMNS := {
	"avs": "av", "peers": "peer", "names": "name", "scores": "scores", "aims": "aim_time", "ins": "in",
	"gone": "gone", "teed": "teed", "lies": "lie", "missed": "missed", "prizes": "prize",
}
## Everyone leaves the final board by themselves. This is for the ones who do not.
const _CARD_TIME := 240.0

var _karts: Array = []
var _matches: Array = []
var _jobs: Array[Dictionary] = []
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


func _process(delta: float) -> void:
	if not ToonNet.is_authority():
		return
	_collect_shots()
	_tick(delta)
	_since += delta
	# With nobody golfing, a slow repeat is enough for players who just arrived.
	if _since >= (0.1 if _anyone() else 2.0):
		_since = 0.0
		_publish()


func _anyone() -> bool:
	if not _matches.is_empty():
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
		if not (item is Dictionary):
			continue
		var game: Dictionary = item
		var slot := (game.get("avs", []) as Array).find(av)
		var gone: Array = game.get("gone", [])
		if slot >= 0 and not (slot < gone.size() and bool(gone[slot])):
			return game
	return {}


## The recording for the stroke being played, or nothing if it has not come yet.
static func shot_of(game: Dictionary) -> Dictionary:
	var state := ToonNet.latest(_SHOTS % int(game.get("id", 0)))
	return state if int(state.get("shot", -1)) == int(game.get("shot", 0)) else {}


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
	elif kind == "here":
		_arrive(peer)
	elif kind == "prize":
		_show_prize(peer, a, int(b))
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
	# A golfer taken off the course can close a match while this is looking.
	for game: Dictionary in _matches.duplicate():
		game["clock"] = float(game["clock"]) + delta
		game["timer"] = float(game["timer"]) - delta
		if float(game["timer"]) > 0.0:
			continue
		var phase := String(game["phase"])
		if phase == "load":
			_begin(game)
		elif phase == "fly":
			_next_golfer(game)
		elif phase == "tee":
			_ready_player(game)
		elif phase == "aim":
			_run_out(game)
		elif phase == "roll":
			_land(game)
		elif phase == "sunk":
			_next_golfer(game)
		elif phase == "card":
			finished.append(game)
	for game: Dictionary in finished:
		_close(game)


func _close(game: Dictionary) -> void:
	_matches.erase(game)
	ToonNet.forget(_SHOTS % int(game["id"]))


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
	var empty: Array = []
	for game: Dictionary in _matches:
		var slot := _slot_of(game, peer)
		if slot < 0:
			continue
		var player: Dictionary = game["players"][slot]
		player["gone"] = true
		if _still_playing(game).is_empty():
			empty.append(game)
			continue
		var phase := String(game["phase"])
		if phase == "load":
			_begin_if_ready(game)
		elif slot == int(game["turn"]) and phase in ["tee", "aim"]:
			_next_golfer(game)
	for game: Dictionary in empty:
		_close(game)


func _slot_of(game: Dictionary, peer: int) -> int:
	var players: Array = game["players"]
	for slot: int in players.size():
		if int(players[slot]["peer"]) == peer and not bool(players[slot]["gone"]):
			return slot
	return -1


func _still_playing(game: Dictionary) -> Array:
	var out: Array = []
	for player: Dictionary in game["players"]:
		if not bool(player["gone"]):
			out.append(player)
	return out


## The match where it is this golfer's turn to do something.
func _turn_of(peer: int, phase: String) -> Dictionary:
	var game := _current(peer)
	if game.is_empty() or String(game["phase"]) != phase:
		return {}
	return game if int(_player(game)["peer"]) == peer else {}


func _tee(peer: int, tee: int) -> void:
	var game := _turn_of(peer, "tee")
	if game.is_empty():
		return
	var player := _player(game)
	var tees: Array = MiniGolfRules.hole(_hole_id(game))["tees"]
	player["tee"] = posmod(tee, tees.size())
	player["lie"] = tees[int(player["tee"])]


func _confirm(peer: int) -> void:
	var game := _turn_of(peer, "tee")
	if not game.is_empty():
		_ready_player(game)


func _aim(peer: int, aim: float) -> void:
	var game := _turn_of(peer, "aim")
	if not game.is_empty() and is_finite(aim):
		game["aim"] = aim


func _swing(peer: int, hold: float, aim: float) -> void:
	var game := _turn_of(peer, "aim")
	if game.is_empty() or not is_finite(aim) or not is_finite(hold):
		return
	_player(game)["missed"] = 0
	game["aim"] = aim
	_strike(game, MiniGolfRules.power_from_hold(hold))


## The minute to aim ran out. The first time is a tap that goes nowhere and a
## warning. The second time in a row takes the golfer off the course.
func _run_out(game: Dictionary) -> void:
	var player := _player(game)
	player["missed"] = int(player["missed"]) + 1
	if int(player["missed"]) >= MiniGolfRules.MISSED_TURNS:
		_drop(int(player["peer"]))
		return
	_strike(game, 0)


func _arrive(peer: int) -> void:
	var game := _current(peer)
	if game.is_empty():
		return
	game["players"][_slot_of(game, peer)]["here"] = true
	_begin_if_ready(game)


func _begin_if_ready(game: Dictionary) -> void:
	if String(game["phase"]) != "load":
		return
	for player: Dictionary in _still_playing(game):
		if not bool(player["here"]):
			return
	_begin(game)


## The trophies and cups each golfer just won, so the others can see them too.
func _show_prize(peer: int, trophies: int, cups: int) -> void:
	for game: Dictionary in _matches:
		var slot := _slot_of(game, peer)
		if slot >= 0 and String(game["phase"]) == "card":
			game["players"][slot]["prize"] = [trophies, cups]


func _launch(kart: Dictionary) -> void:
	var seats: Array = kart["seats"]
	if seats.is_empty():
		return
	var course := int(kart["course"])
	var players: Array = []
	for seat: Dictionary in seats:
		players.append({
			"peer": int(seat["peer"]),
			"av": int(seat["av"]),
			"name": String(seat["name"]),
			"scores": [],
			"in": false,
			"gone": false,
			"here": false,
			"teed": false,
			"tee": 1,
			"lie": Vector3.ZERO,
			"aim_time": 0.0,
			"missed": 0,
			"prize": [],
		})
	kart["seats"] = []
	kart["wait"] = -1.0
	var game := {
		"id": _seq,
		"kart": int(kart["index"]),
		"course": course,
		"holes": MiniGolfRules.pick(course),
		"hole_i": 0,
		"phase": "load",
		"timer": _LOAD_TIME,
		"clock": 0.0,
		"since": 0.0,
		"turn": 0,
		"aim": 0.0,
		"shot": 0,
		"players": players,
		"ranks": [],
		"tie_break": -1,
	}
	_seq += 1
	_set_hole(game)
	_matches.append(game)


## Puts every ball on its tee. The camera flies over the hole first.
func _set_hole(game: Dictionary) -> void:
	var info := MiniGolfRules.hole(_hole_id(game))
	MiniGolfRules.course(_hole_id(game))
	var tees: Array = info["tees"]
	for player: Dictionary in game["players"]:
		(player["scores"] as Array).append(0)
		player["in"] = false
		player["teed"] = false
		player["tee"] = mini(1, tees.size() - 1)
		player["lie"] = tees[int(player["tee"])]
	game["turn"] = -1
	game["aim"] = float(info["aim"])


func _begin(game: Dictionary) -> void:
	_enter(game, "fly", MiniGolfRules.fly_time(_hole_id(game)))


## since is the course clock when this part of the round began.
func _enter(game: Dictionary, phase: String, time: float) -> void:
	game["phase"] = phase
	game["timer"] = time
	game["since"] = float(game["clock"])


func _ready_player(game: Dictionary) -> void:
	_player(game)["teed"] = true
	_enter(game, "aim", MiniGolfRules.AIM_TIME)


func _strike(game: Dictionary, power: int) -> void:
	var player := _player(game)
	player["aim_time"] = float(player["aim_time"]) + clampf(MiniGolfRules.AIM_TIME - float(game["timer"]), 0.0, MiniGolfRules.AIM_TIME)
	game["shot"] = int(game["shot"]) + 1
	_enter(game, "roll", _CARD_TIME)
	var job := {
		"game": game,
		"course": MiniGolfRules.course(_hole_id(game)),
		"start": player["lie"],
		"aim": float(game["aim"]),
		"power": float(power),
		"when": float(game["clock"]) + MiniGolfRules.ROLL.CONTACT,
		"box": [],
	}
	job["task"] = WorkerThreadPool.add_task(_work.bind(job["course"], job["start"], job["aim"], job["power"], job["when"], job["box"]))
	_jobs.append(job)


## Runs on another thread, so it only touches what it was handed.
func _work(course: MiniGolfRules.ROLL, start: Vector3, aim: float, power: float, when: float, box: Array) -> void:
	box.append(course.shot(start, aim, power, when))


## Hands out the recordings that are ready.
func _collect_shots() -> void:
	for index: int in range(_jobs.size() - 1, -1, -1):
		var job: Dictionary = _jobs[index]
		if not WorkerThreadPool.is_task_completed(int(job["task"])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(job["task"]))
		_jobs.remove_at(index)
		var game: Dictionary = job["game"]
		if _matches.has(game) and String(game["phase"]) == "roll":
			_play_shot(game, (job["box"] as Array)[0])


func _exit_tree() -> void:
	for job: Dictionary in _jobs:
		WorkerThreadPool.wait_for_task_completion(int(job["task"]))
	_jobs.clear()


func _play_shot(game: Dictionary, shot: Dictionary) -> void:
	var player := _player(game)
	var scores: Array = player["scores"]
	var strokes := int(scores[int(game["hole_i"])]) + 1
	scores[int(game["hole_i"])] = strokes
	player["lie"] = shot["end"]
	player["in"] = bool(shot["in"]) or strokes >= int(MiniGolfRules.hole(_hole_id(game))["swings"])
	var spent := float(game["clock"]) - float(game["since"])
	game["timer"] = maxf(MiniGolfRules.ROLL.CONTACT + float(shot["time"]) + _SETTLE - spent, 0.1)
	var sent := shot.duplicate()
	sent.erase("end")
	sent["shot"] = int(game["shot"])
	ToonNet.publish(_SHOTS % int(game["id"]), sent)
	_publish()


func _land(game: Dictionary) -> void:
	if bool(_player(game)["in"]):
		_enter(game, "sunk", _SUNK_TIME)
		return
	_next_golfer(game)


## selectNextGolfer. Around the list, past anyone who is finished or gone.
func _next_golfer(game: Dictionary) -> void:
	var players: Array = game["players"]
	var start := int(game["turn"])
	for step: int in players.size():
		var slot := posmod(start + 1 + step, players.size())
		var player: Dictionary = players[slot]
		if bool(player["in"]) or bool(player["gone"]):
			continue
		game["turn"] = slot
		if bool(player["teed"]):
			game["aim"] = _first_aim(game)
			_enter(game, "aim", MiniGolfRules.AIM_TIME)
		else:
			game["aim"] = float(MiniGolfRules.hole(_hole_id(game))["aim"])
			_enter(game, "tee", MiniGolfRules.TEE_TIME)
		return
	_next_hole(game)


func _next_hole(game: Dictionary) -> void:
	if int(game["hole_i"]) + 1 >= (game["holes"] as Array).size():
		_rank(game)
		_enter(game, "card", _CARD_TIME)
		return
	game["hole_i"] = int(game["hole_i"]) + 1
	_set_hole(game)
	_begin(game)


func _skip_hole(peer: int) -> void:
	var game := _current(peer)
	if not game.is_empty() and String(game["phase"]) != "load":
		_next_hole(game)


## calcRankings. The fewest strokes win, and the least time spent aiming breaks a tie.
func _rank(game: Dictionary) -> void:
	var players: Array = game["players"]
	var order: Array[int] = []
	var ranks: Array[int] = []
	for slot: int in players.size():
		ranks.append(-1)
		if not bool(players[slot]["gone"]):
			order.append(slot)
	order.sort_custom(func(a: int, b: int) -> bool:
		var left := _total(players[a])
		var right := _total(players[b])
		return left < right or (left == right and float(players[a]["aim_time"]) < float(players[b]["aim_time"]))
	)
	for place: int in order.size():
		var slot := order[place]
		ranks[slot] = place + 1
		if place == 0:
			continue
		var ahead := order[place - 1]
		if _total(players[slot]) == _total(players[ahead]) and is_equal_approx(float(players[slot]["aim_time"]), float(players[ahead]["aim_time"])):
			ranks[slot] = ranks[ahead]
	game["ranks"] = ranks
	if order.size() > 1 and _total(players[order[0]]) == _total(players[order[1]]):
		game["tie_break"] = order[0]


func _total(player: Dictionary) -> int:
	var sum := 0
	for score: int in player["scores"]:
		sum += score
	return sum


## A golfer's first stroke starts out along the tee. After that they face the cup.
func _first_aim(game: Dictionary) -> float:
	var player := _player(game)
	var info := MiniGolfRules.hole(_hole_id(game))
	if int((player["scores"] as Array)[int(game["hole_i"])]) == 0:
		return float(info["aim"])
	var way: Vector3 = (info["cup"] as Vector3) - (player["lie"] as Vector3)
	return atan2(way.z, way.x) if Vector2(way.x, way.z).length() > 0.01 else float(game["aim"])


func _hole_id(game: Dictionary) -> int:
	var holes: Array = game["holes"]
	return int(holes[int(game["hole_i"])])


func _player(game: Dictionary) -> Dictionary:
	var players: Array = game["players"]
	if players.is_empty():
		return {}
	return players[clampi(int(game["turn"]), 0, players.size() - 1)]


func _current(peer: int) -> Dictionary:
	for game: Dictionary in _matches:
		if String(game["phase"]) != "card" and _slot_of(game, peer) >= 0:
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
		if int(game["kart"]) == kart_index and String(game["phase"]) != "card":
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
	for game: Dictionary in _matches:
		var row := {}
		for key: String in ["id", "course", "hole_i", "holes", "phase", "clock", "since", "turn", "aim", "shot", "ranks", "tie_break"]:
			row[key] = game[key]
		row["hole"] = _hole_id(game)
		row["timer"] = maxf(float(game["timer"]), 0.0)
		for key: String in _COLUMNS:
			var column: Array = []
			for player: Dictionary in game["players"]:
				column.append(player[_COLUMNS[key]])
			row[key] = column
		matches.append(row)
	return {"karts": karts, "matches": matches}
