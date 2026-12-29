extends RefCounted

## One group's boss fight, kept by the district server. facility_trips.gd makes
## one for each trip up a boss elevator, so two groups never share a boss.
##
## The original boss waited on a barrier before each round. Here everyone says
## when they are ready, and the round opens for the whole group at once. One
## Toon's game (the opener) works out the Cogs, and the server holds the battle.

const _SIMS := {
	"vp": "res://scenes/cog_hq/vp_district.gd",
	"cfo": "res://scenes/cog_hq/cfo_district.gd",
	"cj": "res://scenes/cog_hq/cj_district.gd",
	"ceo": "res://scenes/cog_hq/ceo_district.gd",
	"crd": "res://scenes/cog_hq/crd_district.gd",
}
const _LAST_ROUNDS := {
	"sabotage": "res://scenes/cog_hq/crd_district.gd",
	"review": "res://scenes/cog_hq/crd_review_district.gd",
}
## Rounds that begin with a Cog battle.
const BATTLES: PackedStringArray = ["cogs", "skele", "cogs2"]
## The longest a group waits for its slowest Toon.
const _WAIT := 60.0
## How long the opener has to send the Cogs before someone else is asked.
const _OPEN := 6.0
## The cutscenes with a Skip Cutscene button.
const _SCENES: PackedStringArray = ["intro", "lesson"]
const _SENDS: PackedStringArray = ["cfo-crane", "cj-shots", "ceo-seat", "crd-flask"]

var kind := ""
var named := ""
var district := 1
var sim: RefCounted
var fights: Node

var _trip: Dictionary
var _phase := ""
var _n := 0
var _team: Array = []
var _opener := 0
var _asked: Array = []
var _open_by := 0.0
var _opened: Dictionary = {}
## Both sides call their next Cogs from one line, as DistributedBossCogAI.reserveSuits.
var _line: Array = []
var _ready: Dictionary = {}
var _since: Dictionary = {}
var _told := ""
var _pub := 0.0
var _serve_seq := 0
## Who wants to skip each cutscene. True for a press, false for a Toon that has already
## seen the end of it. Scenes that got skipped are listed until the next round opens.
var _skips: Dictionary = {}
var _skipped: Array = []


func setup(boss_kind: String, slug: String, trip: Dictionary, street_fights: Node) -> void:
	kind = boss_kind
	named = slug
	district = int(trip["district"])
	_trip = trip
	fights = street_fights
	sim = (load(String(_SIMS[kind])) as GDScript).new()


## Everyone who has walked in, lowest number first.
func arrived() -> Array:
	var found: Array = []
	for peer: int in _trip["peers"]:
		if int(_trip["peers"][peer]["floor"]) >= 0:
			found.append(peer)
	found.sort()
	return found


## The one whose game moves the goons, lawyers and diners.
func lead() -> int:
	var here := arrived()
	return int(here[0]) if not here.is_empty() else 0


func send(channel: String, state: Dictionary) -> void:
	ToonNet.publish("%s:%s" % [channel, named], state)


func tick(delta: float) -> void:
	_tick_rounds()
	var here := arrived()
	if kind == "vp":
		if bool(sim.call("running")):
			var state: Dictionary = sim.call("tick", delta, _near())
			_pub -= delta
			if bool(sim.call("take_dirty")) or _pub <= 0.0:
				_pub = 0.2
				send("vp-pies", state)
	elif kind == "cj":
		if bool(sim.call("running")) and bool(sim.call("take_dirty")):
			send("cj-scale", sim.call("snapshot"))
	elif bool(sim.call("running")):
		sim.call("tick", delta, here)
		if bool(sim.call("take_dirty")):
			send(kind + "-boss", sim.call("snapshot"))
	_publish()


func ready(peer: int, phase: String, seen: int) -> void:
	if phase == "" or (phase == _phase and seen != _n):
		return
	if not _ready.has(phase):
		_ready[phase] = {}
		_since[phase] = ToonNet.now()
	_ready[phase][peer] = true
	_tick_rounds()
	_publish()


func open(peer: int, payload: Dictionary) -> void:
	var side := clampi(int(payload.get("side", 0)), 0, 1)
	if peer != _opener or not BATTLES.has(_phase) or _opened.has(side):
		return
	var riders: Array = []
	for id: int in payload.get("peers", []):
		if (_trip["peers"] as Dictionary).has(id):
			var card := ToonNet.latest("toon:%d" % id)
			riders.append({
				"id": id, "seat": riders.size(), "name": String(card.get("name", "Toon")),
				"hp": int(card.get("hp", 15)), "max_hp": int(card.get("max_hp", 15)),
			})
	_opened[side] = true
	if riders.is_empty():
		return
	_line.append_array(payload.get("reserves", []))
	var origin: Vector3 = payload.get("origin", Vector3.ZERO)
	var round_number := int(payload.get("round", 1))
	fights.call("open_roster", district, side_slug(round_number, side),
		payload.get("active", []), _line, riders, origin,
		float(payload.get("yaw", 180.0)), 0, [origin.x, origin.y, origin.z], false, 0, round_number, payload.get("spawn"))


func side_slug(round_number: int, side: int) -> String:
	return "boss_%s_%d_%s:%s" % [kind, round_number, "b" if side == 1 else "a", named.get_slice(":", 1)]


## A press of the Skip Cutscene button, or word that a Toon's cutscene is over.
func skip(peer: int, scene: String, done: bool) -> void:
	if not _SCENES.has(scene) or _skipped.has(scene) or not (_trip["peers"] as Dictionary).has(peer):
		return
	if not _skips.has(scene):
		_skips[scene] = {}
	if not (_skips[scene] as Dictionary).has(peer) or done:
		_skips[scene][peer] = not done or bool((_skips[scene] as Dictionary).get(peer, false))
	_count_skips()
	_publish()


## More than half of the group is enough. Toons that finished watching are only waiting,
## so they agree with anyone who asks, but they never cut it short by themselves.
func _count_skips() -> void:
	for scene: String in _skips.keys():
		var votes: Dictionary = _skips[scene]
		if votes.values().has(true) and votes.size() * 2 > (_trip["peers"] as Dictionary).size():
			_skipped.append(scene)
			_skips.erase(scene)


func leave(peer: int) -> void:
	for scene: String in _skips:
		(_skips[scene] as Dictionary).erase(peer)
	_count_skips()
	for phase: String in _ready:
		(_ready[phase] as Dictionary).erase(peer)
	for channel in _SENDS:
		ToonNet.forget("%s:%d" % [channel, peer])
	if kind == "cfo":
		sim.call("claim", peer, -1)


func close() -> void:
	_end_battles()
	for channel: String in ["boss", "vp-pies", "cfo-boss", "cfo-field", "cj-scale", "cj-field", "ceo-boss", "ceo-field", "ceo-serve", "crd-boss"]:
		ToonNet.forget("%s:%s" % [channel, named])


# The rounds.


func _tick_rounds() -> void:
	var fighting := _fighting()
	for phase: String in _ready.keys():
		if fighting:
			# The other side is still in its battle. That is not dawdling.
			_since[phase] = ToonNet.now()
		var all := not (_ready[phase] as Dictionary).is_empty()
		for peer: int in _trip["peers"]:
			if not (_ready[phase] as Dictionary).has(peer):
				all = false
		if all or ToonNet.now() - float(_since[phase]) > _WAIT:
			_release(phase)
			return
	if BATTLES.has(_phase) and _opened.is_empty() and ToonNet.now() > _open_by:
		_ask()


func _release(phase: String) -> void:
	_ready.erase(phase)
	_since.erase(phase)
	_end_battles()
	_phase = phase
	_n += 1
	_skips.clear()
	_skipped.clear()
	_team = arrived()
	_opened.clear()
	_line = []
	_asked.clear()
	_opener = 0
	if kind == "crd" and _LAST_ROUNDS.has(phase):
		# The boss's two rounds have a script each.
		sim = (load(String(_LAST_ROUNDS[phase])) as GDScript).new()
		sim.call("begin", _team.size())
	if BATTLES.has(phase):
		_ask()


## Whoever opens it. If that game has gone quiet, the next one gets a turn.
func _ask() -> void:
	_open_by = ToonNet.now() + _OPEN
	var here := arrived()
	if here.is_empty():
		return
	for peer: int in here:
		if not _asked.has(peer):
			_asked.append(peer)
			_opener = peer
			return
	_asked = [here[0]]
	_opener = here[0]


func _mine(fight: Dictionary) -> bool:
	return int(fight.get("district", -1)) == district and String(fight.get("slug", "")).begins_with("boss_") \
			and String(fight.get("slug", "")).get_slice(":", 1) == named.get_slice(":", 1) and String(fight.get("state", "")) != "gone"


func _fighting() -> bool:
	for fight: Dictionary in fights.get("_fights"):
		if _mine(fight):
			return true
	return false


func _end_battles() -> void:
	for fight: Dictionary in (fights.get("_fights") as Array).duplicate():
		if _mine(fight):
			fights.call("end_fight", int(fight["id"]))


func _publish() -> void:
	var state := {"phase": _phase, "n": _n, "team": _team, "peers": arrived(), "lead": lead(), "opener": _opener,
		"skips": _skips.duplicate(true), "skipped": _skipped.duplicate(), "group": (_trip["peers"] as Dictionary).size()}
	var key := str(state)
	if key == _told:
		return
	_told = key
	send("boss", state)


# The last rounds. Each game reports what its own Toon did.


## The V.P.'s nearBubble. Only Toons within 50 of him get gears thrown at them.
func _near() -> Array:
	var at: Vector3 = sim.call("spot")
	var near: Array = []
	for peer: int in arrived():
		var card := ToonNet.latest("toon:%d" % peer)
		var where := Vector3(float(card.get("x", 0.0)), float(card.get("y", 0.0)), float(card.get("z", 0.0)))
		if where.distance_to(at) <= 50.0:
			near.append(peer)
	return near


func vp_begin() -> void:
	if kind == "vp":
		sim.call("begin")


## Returns the laff that hit costs the sender.
func vp_hit(peer: int, what: String) -> int:
	return int(sim.call("hit", what, peer, _near())) if kind == "vp" else 0


func vp_throw(peer: int, row: Array) -> void:
	if kind == "vp":
		sim.callv("note_throw", [peer] + row)


func cfo_begin() -> void:
	if kind != "cfo":
		return
	sim.call("begin")
	send("cfo-boss", sim.call("snapshot"))


func cfo_field(peer: int, state: Dictionary) -> void:
	if kind != "cfo" or peer != lead():
		return
	state["peer"] = peer
	send("cfo-field", state)


func cfo_crane(peer: int, state: Dictionary) -> void:
	if kind != "cfo":
		return
	state["crane"] = int(sim.call("claim", peer, int(state.get("want", -1))))
	state["peer"] = peer
	ToonNet.publish("cfo-crane:%d" % peer, state)
	if bool(sim.call("take_dirty")):
		send("cfo-boss", sim.call("snapshot"))


func cfo_hit(serial: int, what: String, impact: float, scale: float) -> void:
	if kind != "cfo":
		return
	sim.call("hit", serial, what, impact, scale)
	send("cfo-boss", sim.call("snapshot"))


func cj_begin(hp: int, maximum: int) -> void:
	if kind != "cj":
		return
	sim.call("begin", hp, maximum)
	send("cj-scale", sim.call("snapshot"))


func cj_hit(serial: int, what: String, amount: int) -> void:
	if kind != "cj" or not bool(sim.call("running")):
		return
	sim.call("hit", serial, what, amount)
	send("cj-scale", sim.call("snapshot"))


func cj_field(peer: int, state: Dictionary) -> void:
	if kind != "cj" or peer != lead():
		return
	state["peer"] = peer
	send("cj-field", state)


func cj_shots(peer: int, state: Dictionary) -> void:
	if kind != "cj":
		return
	state["peer"] = peer
	ToonNet.publish("cj-shots:%d" % peer, state)


func ceo_begin(tables: int, flat_for: int) -> void:
	if kind != "ceo":
		return
	sim.call("begin", tables, flat_for)
	send("ceo-boss", sim.call("snapshot"))


func ceo_hit(serial: int, what: String, amount: int) -> void:
	if kind != "ceo" or not bool(sim.call("running")):
		return
	sim.call("hit", serial, what, amount)
	send("ceo-boss", sim.call("snapshot"))


func ceo_field(peer: int, state: Dictionary) -> void:
	if kind == "ceo" and peer == lead():
		send("ceo-field", state)


func crd_pull(machine: int, lever: int) -> void:
	if kind != "crd" or _phase != "sabotage":
		return
	sim.call("pull", machine, lever)
	if bool(sim.call("take_dirty")):
		send("crd-boss", sim.call("snapshot"))


func crd_splash(peer: int, color: int) -> void:
	if kind != "crd" or _phase != "review":
		return
	sim.call("splash", peer, color)
	if bool(sim.call("take_dirty")):
		send("crd-boss", sim.call("snapshot"))


## What a Toon holds, and each throw, for the others to see.
func crd_flask(peer: int, color: int, toss: int) -> void:
	if kind == "crd":
		ToonNet.publish("crd-flask:%d" % peer, {"color": clampi(color, 0, 7), "toss": toss})


func ceo_serve(index: int) -> void:
	if kind != "ceo":
		return
	_serve_seq += 1
	send("ceo-serve", {"seq": _serve_seq, "index": index})


func ceo_seat(peer: int, state: Dictionary) -> void:
	if kind != "ceo" or not bool(sim.call("running")):
		return
	var station := String(state.get("station", ""))
	var spot := int(state.get("table", -1)) if station == "bottle" else int(state.get("index", -1))
	state["ok"] = bool(sim.call("seat", peer, station, spot))
	state["peer"] = peer
	ToonNet.publish("ceo-seat:%d" % peer, state)
	if bool(sim.call("take_dirty")):
		send("ceo-boss", sim.call("snapshot"))
