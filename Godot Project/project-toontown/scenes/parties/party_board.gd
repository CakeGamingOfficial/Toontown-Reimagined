extends Node

## Everything the toons at one party do together. The district keeps a room for
## each party, runs the rounds in it, and tells only the toons who are there.
## Offline play is the same board with one toon in the room.
##
## A room holds one record for each activity on the grounds. Its name is the
## activity and the spot it stands on, "tug:spot_5_4_3".

signal changed(spot: String)
signal heard(spot: String, kind: String, data: Dictionary)

const _HALL := preload("res://scenes/parties/party_hall.gd")
const _STATIONS: PackedStringArray = ["tug", "cog", "catch", "cannon", "trampoline", "jukebox", "fireworks"]
const _TEAM := 4
const _WAIT := 12.0
const _WAIT_ALL := 3.5
const _TUG_LENGTH := 40.0
const _TUG_FALL := 6.0
## Seconds, then the speed to match.
const TUG_PHASES: Array[Vector2] = [
	Vector2(8.0, 5.0), Vector2(5.0, 6.0), Vector2(6.0, 6.0),
	Vector2(6.0, 7.0), Vector2(7.0, 7.0), Vector2(8.0, 8.0),
]
const _COG_LENGTH := 90.0
const _COG_EDGE := 12.5
const _COG_SHOVE := 1.1
const _COG_LEAN := 0.42
const CATCH_LENGTH := 80.0
const _SONG_MIN := 50.0
const _SONG_GAP := 2.5
const _SONGS_EACH := 3
const _SONGS_ALL := 20

## The district's side.
var _rooms: Dictionary = {}
var _room_of: Dictionary = {}
var _count := 0
var _since := 0.0
## This player's side.
var _seen: Dictionary = {}
var _here := ""


static func board() -> Node:
	var net := ToonNet.live()
	return net.get_node_or_null("PartyBoard") if net != null else null


# ---- What a player's game calls -------------------------------------------


func enter(key: String) -> void:
	_here = key
	_seen.clear()
	tell("", "enter", {"key": key})


func leave() -> void:
	if _here == "":
		return
	tell("", "exit", {})
	_here = ""
	_seen.clear()


func seen(spot: String) -> Dictionary:
	return _seen.get(spot, {})


func tell(spot: String, kind: String, data: Dictionary = {}, fast: bool = false) -> void:
	if ToonNet.is_authority():
		_hear(ToonNet.peer_id(), spot, kind, data)
		return
	var link := multiplayer.multiplayer_peer
	if not ToonNet.networked() or link == null or link.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if fast:
		_ask_fast.rpc_id(1, spot, kind, data)
	else:
		_ask.rpc_id(1, spot, kind, data)


@rpc("any_peer", "reliable")
func _ask(spot: String, kind: String, data: Dictionary) -> void:
	if ToonNet.is_authority():
		_hear(multiplayer.get_remote_sender_id(), spot, kind, data)


@rpc("any_peer", "unreliable_ordered")
func _ask_fast(spot: String, kind: String, data: Dictionary) -> void:
	if ToonNet.is_authority():
		_hear(multiplayer.get_remote_sender_id(), spot, kind, data)


@rpc("authority", "reliable")
func _told(spot: String, state: Dictionary) -> void:
	_take(spot, state)


@rpc("authority", "unreliable_ordered")
func _told_fast(spot: String, state: Dictionary) -> void:
	_take(spot, state)


@rpc("authority", "reliable")
func _event(spot: String, kind: String, data: Dictionary) -> void:
	heard.emit(spot, kind, data)


func _take(spot: String, state: Dictionary) -> void:
	# A quick update can arrive behind the slower one that ended the round.
	if int(state.get("n", 0)) < int(seen(spot).get("n", 0)):
		return
	_seen[spot] = state
	changed.emit(spot)


# ---- The district -----------------------------------------------------------


func drop(peer: int) -> void:
	var key := String(_room_of.get(peer, ""))
	_room_of.erase(peer)
	var room: Dictionary = _rooms.get(key, {})
	if room.is_empty():
		return
	(room["members"] as Dictionary).erase(peer)
	for spot in (room["games"] as Dictionary).keys():
		_quit(room, String(spot), peer)
	_count_heads(key, room)
	if (room["members"] as Dictionary).is_empty():
		_rooms.erase(key)


func _count_heads(key: String, room: Dictionary) -> void:
	var hall := _HALL.live()
	if hall != null:
		hall.call("crowd", key, (room["members"] as Dictionary).size())


func _hear(peer: int, spot: String, kind: String, data: Dictionary) -> void:
	if kind == "enter":
		_enter_room(peer, String(data.get("key", "")))
		return
	if kind == "exit":
		drop(peer)
		return
	var room: Dictionary = _rooms.get(String(_room_of.get(peer, "")), {})
	var station := spot.get_slice(":", 0)
	if room.is_empty() or spot.length() > 48 or not _STATIONS.has(station):
		return
	var games: Dictionary = room["games"]
	var game: Dictionary = games.get(spot, {})
	if game.is_empty() and games.size() >= 60:
		return
	match kind:
		"join":
			_join(room, spot, station, peer, clampi(int(data.get("team", 0)), 0, 1))
		"quit":
			_quit(room, spot, peer)
		"pull":
			if String(game.get("phase", "")) == "play" and (game["who"] as Dictionary).has(peer):
				(game["pull"] as Dictionary)[peer] = clampf(float(data.get("force", 0.0)), 0.0, 20.0)
		"pie":
			if (game.get("who", {}) as Dictionary).has(peer):
				var pie := {"peer": peer, "team": int(game["who"][peer]), "z": clampf(float(data.get("z", 0.0)), -20.0, 20.0), "power": clampf(float(data.get("power", 0.0)), 0.0, 1.0)}
				_shout(room, spot, "pie", pie, peer)
		"hit":
			_cog_hit(room, spot, game, peer, int(data.get("cog", -1)), bool(data.get("head", false)))
		"take":
			_catch_take(room, spot, game, peer, int(data.get("drop", -1)))
		"claim":
			if not game.is_empty() and int(game.get("holder", 0)) != 0 and int(game["holder"]) != peer:
				_whisper(peer, spot, "busy", {})
				return
			if game.is_empty():
				game = {"phase": "seat", "who": {}, "best": 0, "name": ""}
				games[spot] = game
			game["holder"] = peer
			game["yaw"] = 0.0
			game["pitch"] = 45.0
			_whisper(peer, spot, "yours", {})
			_send(room, spot)
		"aim":
			if int(game.get("holder", 0)) == peer:
				game["yaw"] = clampf(float(data.get("yaw", 0.0)), -90.0, 90.0)
				game["pitch"] = clampf(float(data.get("pitch", 45.0)), 0.0, 90.0)
				_send(room, spot, true)
		"height":
			var feet := clampi(int(data.get("feet", 0)), 0, 200)
			if int(game.get("holder", 0)) == peer and feet > int(game.get("best", 0)):
				game["best"] = feet
				game["name"] = _name_of(peer)
				_send(room, spot)
		"song":
			_song(room, spot, game, peer, data)
		"top":
			var queue: Array = game.get("queue", [])
			var pick := int(data.get("at", -1))
			if _hosts(peer, String(_room_of[peer])) and pick > 0 and pick < queue.size():
				queue.push_front(queue.pop_at(pick))
				_send(room, spot)
		"fire":
			if station == "fireworks" and game.is_empty() and _hosts(peer, String(_room_of[peer])) and _HALL.live().call("light", String(_room_of[peer])):
				games[spot] = {"phase": "fire", "who": {}, "at": int(ToonNet.now()), "delay": 5}
				_send(room, spot)


func _enter_room(peer: int, key: String) -> void:
	drop(peer)
	if key == "" or key.length() > 80:
		return
	var hall := _HALL.live()
	var inside := ((_rooms.get(key, {}) as Dictionary).get("members", {}) as Dictionary).size()
	var why := String(hall.call("door", peer, key, inside)) if hall != null else "wait"
	if why != "in":
		_whisper(peer, "", "door", {"why": why})
		return
	if not _rooms.has(key):
		_rooms[key] = {"members": {}, "games": {}}
	var room: Dictionary = _rooms[key]
	(room["members"] as Dictionary)[peer] = true
	_room_of[peer] = key
	_count_heads(key, room)
	for spot in room["games"]:
		_send(room, String(spot), false, peer)


## The toon who planned this party.
func _hosts(peer: int, key: String) -> bool:
	var hall := _HALL.live()
	return hall != null and bool(hall.call("hosts", peer, key))


func _name_of(peer: int) -> String:
	if not ToonNet.networked() or peer == ToonNet.peer_id():
		var style := ToonRoster.selected_style()
		if style != null:
			return style.display_name()
	return String(ToonNet.latest("toon:%d" % peer).get("name", "A Toon"))


func _join(room: Dictionary, spot: String, station: String, peer: int, team: int) -> void:
	if station != "tug" and station != "cog" and station != "catch":
		return
	var games: Dictionary = room["games"]
	var game: Dictionary = games.get(spot, {})
	if game.is_empty() or String(game["phase"]) == "over":
		game = {
			"phase": "wait", "seed": randi_range(1, 1000000000), "who": {}, "slot": {},
			"start": 0.0, "until": ToonNet.now() + _WAIT, "offset": 0.0, "pull": {},
			"cogs": [0.0, 0.0, 0.0], "score": [0, 0], "last": {}, "taken": {}, "heads": 1,
		}
		games[spot] = game
	elif String(game["phase"]) == "play" and station != "catch":
		_whisper(peer, spot, "busy", {})
		return
	var who: Dictionary = game["who"]
	if station != "catch" and who.values().count(team) >= _TEAM:
		_whisper(peer, spot, "full", {})
		return
	who[peer] = team
	var slot := 0
	var used: Array = []
	for other in who:
		if int(other) != peer and int(who[other]) == team:
			used.append(int(game["slot"].get(other, 0)))
	while used.has(slot):
		slot += 1
	(game["slot"] as Dictionary)[peer] = slot
	# Nobody else is coming, so there is nothing to wait for.
	if String(game["phase"]) == "wait" and who.size() >= (room["members"] as Dictionary).size():
		game["until"] = minf(float(game["until"]), ToonNet.now() + _WAIT_ALL)
	_send(room, spot)


func _quit(room: Dictionary, spot: String, peer: int) -> void:
	var games: Dictionary = room["games"]
	var game: Dictionary = games.get(spot, {})
	if game.is_empty():
		return
	if int(game.get("holder", 0)) == peer:
		game["holder"] = 0
		_send(room, spot)
		return
	var who: Dictionary = game["who"]
	if not who.erase(peer):
		return
	for part in ["slot", "pull"]:
		if game.has(part):
			(game[part] as Dictionary).erase(peer)
	if who.is_empty():
		_close(room, spot)
	else:
		_send(room, spot)


func _close(room: Dictionary, spot: String) -> void:
	(room["games"] as Dictionary)[spot] = {"phase": "over", "who": {}, "closed": true}
	_send(room, spot)
	(room["games"] as Dictionary).erase(spot)


func _process(delta: float) -> void:
	if _rooms.is_empty() or not ToonNet.is_authority():
		return
	_since += delta
	if _since < 0.1:
		return
	var step := minf(_since, 0.5)
	_since = 0.0
	var now := ToonNet.now()
	for key in _rooms.keys():
		var room: Dictionary = _rooms[key]
		for spot in (room["games"] as Dictionary).keys():
			var game: Dictionary = room["games"][spot]
			var station := String(spot).get_slice(":", 0)
			if station == "jukebox":
				_play_songs(room, String(spot), game, now)
				continue
			match String(game["phase"]):
				"wait":
					if now >= float(game["until"]):
						_start(room, String(spot), station, game, now)
				"play":
					if station == "tug":
						_tug(room, String(spot), game, step, now)
					elif station == "cog":
						_cog(room, String(spot), game, step, now)
					elif now >= float(game["until"]):
						_finish(room, String(spot), game)
				"over":
					if now >= float(game.get("until", 0.0)):
						(room["games"] as Dictionary).erase(spot)


func _start(room: Dictionary, spot: String, station: String, game: Dictionary, now: float) -> void:
	game["phase"] = "play"
	game["start"] = now
	game["heads"] = maxi((game["who"] as Dictionary).size(), 1)
	var length := {"tug": _TUG_LENGTH, "cog": _COG_LENGTH, "catch": CATCH_LENGTH + 4.0}
	game["until"] = now + float(length[station])
	_send(room, spot)


func _finish(room: Dictionary, spot: String, game: Dictionary) -> void:
	game["phase"] = "over"
	game["until"] = ToonNet.now() + 6.0
	_send(room, spot)


static func tug_speed(elapsed: float) -> float:
	for phase in TUG_PHASES:
		if elapsed < phase.x:
			return phase.y
		elapsed -= phase.x
	return TUG_PHASES[TUG_PHASES.size() - 1].y


## Each side pulls with its toons' average, and a little more for every extra
## pair of hands. An empty side is held by a steady computer toon.
func _tug(room: Dictionary, spot: String, game: Dictionary, step: float, now: float) -> void:
	var ideal := tug_speed(now - float(game["start"]))
	var sides: Array[float] = [0.0, 0.0]
	for team in 2:
		var total := 0.0
		var hands := 0
		for peer in game["who"]:
			if int(game["who"][peer]) == team:
				total += float((game["pull"] as Dictionary).get(peer, 0.0))
				hands += 1
		if hands == 0:
			sides[team] = 4.0 + 0.4 * ideal
		else:
			sides[team] = total / float(hands) * (1.0 + 0.1 * float(hands - 1))
	game["offset"] = clampf(float(game["offset"]) + (sides[1] - sides[0]) * 0.15 * step, -_TUG_FALL, _TUG_FALL)
	if absf(float(game["offset"])) >= _TUG_FALL or now >= float(game["until"]):
		_finish(room, spot, game)
		return
	_send(room, spot, true)


## With nobody on one side, the Cogs lean toward the toons on the other.
func _cog(room: Dictionary, spot: String, game: Dictionary, step: float, now: float) -> void:
	var teams: Array = (game["who"] as Dictionary).values()
	var cogs: Array = game["cogs"]
	var lean := 0.0
	if not teams.has(1):
		lean = _COG_LEAN
	elif not teams.has(0):
		lean = -_COG_LEAN
	for index in 3:
		var at := float(cogs[index])
		# A Cog pushed all the way across stays there.
		if lean != 0.0 and at * signf(lean) > -_COG_EDGE:
			cogs[index] = clampf(at + lean * step, -_COG_EDGE, _COG_EDGE)
	if now >= float(game["until"]):
		_finish(room, spot, game)
		return
	_send(room, spot, true)


## Team 0 stands on the +x side and pushes toward -x.
func _cog_hit(room: Dictionary, spot: String, game: Dictionary, peer: int, index: int, head: bool) -> void:
	if String(game.get("phase", "")) != "play" or index < 0 or index > 2 or not (game["who"] as Dictionary).has(peer):
		return
	var now := ToonNet.now()
	if now - float((game["last"] as Dictionary).get(peer, 0.0)) < 0.3:
		return
	(game["last"] as Dictionary)[peer] = now
	var team := int(game["who"][peer])
	var shove := _COG_SHOVE * (2.0 if head else 1.0) * (-1.0 if team == 0 else 1.0)
	var cogs: Array = game["cogs"]
	cogs[index] = clampf(float(cogs[index]) + shove, -_COG_EDGE, _COG_EDGE)
	var score: Array = game["score"]
	score[team] = int(score[team]) + (3 if head else 1)
	_shout(room, spot, "struck", {"cog": index, "peer": peer}, 0)
	_send(room, spot, true)


## The first toon to say so gets it.
func _catch_take(room: Dictionary, spot: String, game: Dictionary, peer: int, index: int) -> void:
	if String(game.get("phase", "")) != "play" or index < 0 or index > 500 or not (game["who"] as Dictionary).has(peer):
		return
	var taken: Dictionary = game["taken"]
	if taken.has(index):
		return
	taken[index] = peer
	_shout(room, spot, "took", {"drop": index, "peer": peer}, 0)


func _song(room: Dictionary, spot: String, game: Dictionary, peer: int, data: Dictionary) -> void:
	if not spot.begins_with("jukebox:"):
		return
	if game.is_empty():
		game = {"phase": "music", "who": {}, "queue": [], "song": -1, "start": 0.0, "next": 0.0}
		(room["games"] as Dictionary)[spot] = game
	var queue: Array = game["queue"]
	var mine := 0
	for item in queue:
		if int(item["peer"]) == peer:
			mine += 1
	if mine >= _SONGS_EACH or queue.size() >= _SONGS_ALL:
		_whisper(peer, spot, "enough", {})
		return
	queue.append({"song": clampi(int(data.get("song", 0)), 0, 99), "length": clampf(float(data.get("length", 60.0)), 20.0, 240.0), "peer": peer})
	_play_songs(room, spot, game, ToonNet.now(), true)


func _play_songs(room: Dictionary, spot: String, game: Dictionary, now: float, tell_all: bool = false) -> void:
	var queue: Array = game["queue"]
	if now >= float(game["next"]) and (not queue.is_empty() or int(game["song"]) >= 0):
		if queue.is_empty():
			game["song"] = -1
			game["next"] = 0.0
		else:
			var item: Dictionary = queue.pop_front()
			var length := float(item["length"])
			game["song"] = int(item["song"])
			game["start"] = now
			game["stop"] = now + length * maxf(roundf(_SONG_MIN / length), 1.0)
			game["next"] = float(game["stop"]) + _SONG_GAP
		tell_all = true
	if tell_all:
		_send(room, spot)


# ---- Sending ----------------------------------------------------------------


func _send(room: Dictionary, spot: String, fast: bool = false, only: int = 0) -> void:
	var state: Dictionary = ((room["games"] as Dictionary)[spot] as Dictionary).duplicate(true)
	state.erase("last")
	state.erase("pull")
	if fast:
		state.erase("taken")
	_count += 1
	state["n"] = _count
	for peer in room["members"]:
		if only != 0 and int(peer) != only:
			continue
		if int(peer) == ToonNet.peer_id():
			_take(spot, state.duplicate(true))
		elif fast:
			_told_fast.rpc_id(int(peer), spot, state)
		else:
			_told.rpc_id(int(peer), spot, state)


func _whisper(peer: int, spot: String, kind: String, data: Dictionary) -> void:
	if peer == ToonNet.peer_id():
		heard.emit(spot, kind, data)
	else:
		_event.rpc_id(peer, spot, kind, data)


## Everybody at the party, except the one who already knows.
func _shout(room: Dictionary, spot: String, kind: String, data: Dictionary, but: int) -> void:
	for peer in room["members"]:
		if int(peer) != but:
			_whisper(int(peer), spot, kind, data)
