extends Node

## One trip per group for the Cashbot Mints, the D.A. Offices, the Bossbot golf
## courses, the Protobot buildings and the five boss fights. The district server keeps who is riding, the Cogs on each floor
## and the puzzles that are finished. Two groups never share Cogs. The Sellbot
## Factory keeps its own the same way, in factory_board.gd.
##
## A trip's floor is named "<slug>:<trip>:<floor>", and that is also the street
## its battles belong to.

const KINDS := {
	"mint": {"slug": "cashbot_mint", "lobby": "cashbot_trainyard.tscn"},
	"office": {"slug": "lawbot_office", "lobby": "lawbot_da_lobby.tscn"},
	"course": {"slug": "bossbot_course", "lobby": "bossbot_country_club.tscn"},
	"blueprint": {"slug": "protobot_blueprint", "lobby": "protobot_yard.tscn"},
	"shaft": {"slug": "cog_shaft", "lobby": "dig_room.tscn"},
	"vp": {"slug": "sellbot_vp", "lobby": "sellbot_lobby.tscn"},
	"cfo": {"slug": "cashbot_cfo", "lobby": "cashbot_lobby.tscn"},
	"cj": {"slug": "lawbot_cj", "lobby": "lawbot_lobby.tscn"},
	"ceo": {"slug": "bossbot_ceo", "lobby": "bossbot_lobby.tscn"},
	"crd": {"slug": "protobot_crd", "lobby": "protobot_lobby.tscn"},
}
const BOSSES: PackedStringArray = ["vp", "cfo", "cj", "ceo", "crd"]
## The buildings in Protobot HQ, in the order the doors count them.
const PROTO_HALLS: PackedStringArray = ["protobot_blueprint.tscn", "protobot_works.tscn", "protobot_chamber.tscn", "protobot_concept.tscn"]
## What each of those pays, in the same order. The Concept Lab was built last and is
## the easiest: schematics for its boss once the suit is
## finished, and how much more its gags and Cogs count.
const PROTO_SCHEMATICS: Array[int] = [8, 14, 20, 5]
const PROTO_CREDIT: Array[float] = [2.0, 2.5, 3.0, 1.5]
const _PROTOBOTS := preload("res://scenes/cog_hq/protobot_board.gd")
const _MINTS := preload("res://scenes/cog_hq/mint_maker.gd")
const _OFFICES := preload("res://scenes/cog_hq/office_maker.gd")
const _OFFICE_RUN := preload("res://scenes/cog_hq/office_run.gd")
const _COURSES := preload("res://scenes/cog_hq/course_maker.gd")
const _COURSE_RUN := preload("res://scenes/cog_hq/course_run.gd")
const _ROOM := preload("res://scenes/cog_hq/boss_room.gd")
## The mark a helper button leaves, before its room.
const HELPED := "help:"
const _BOARD := 16.0
## ElevatorConstants gives every boss elevator thirty seconds.
const _LONG_BOARD := 31.0
const _LATE := 1.5
const _MAX := 4
const _BOSS_MAX := 8
## How long someone may take to load in before the server gives up on them.
const _LOADING := 240.0
## Cog ids here stay clear of the streets and the factory.
const _FIRST_COG := 5000001

static var _seat_seq := -1

var _trips: Dictionary = {}
var _peer: Dictionary = {}
var _cars: Dictionary = {}
var _next := 1
var _next_cog := _FIRST_COG
var _next_seq := 1
var _wait := 0.0


# What a player's own game asks.


static func is_slug(the_slug: String) -> bool:
	return kind_of(the_slug) != ""


static func kind_of(the_slug: String) -> String:
	var base := the_slug.get_slice(":", 0)
	for kind: String in KINDS:
		if String(KINDS[kind]["slug"]) == base:
			return kind
	return ""


static func send(action: String, payload: Dictionary) -> void:
	ToonNet.facility_act(action, payload)


## Takes a seat in a car or kart. Everyone who sits down before it leaves is on
## the same trip.
static func seat(kind: String, which: int) -> void:
	_seat_seq = int(mine().get("seq", -1))
	send("seat", {"kind": kind, "which": which})


static func unseat() -> void:
	send("unseat", {})


static func mine() -> Dictionary:
	return ToonNet.latest("facility-self:%d" % ToonNet.peer_id())


## Which standing place in the car is this player's. The first one until the server answers.
static func spot() -> int:
	return clampi(int(mine().get("spot", 0)), 0, 7)


## The trip this seat belongs to, or {} until the server has answered.
static func seated(kind: String, which: int) -> Dictionary:
	var info := mine()
	if int(info.get("trip", 0)) <= 0 or int(info.get("seq", -1)) == _seat_seq:
		return {}
	if String(info.get("kind", "")) != kind or int(info.get("which", -1)) != which:
		return {}
	return info


## Seconds until the car leaves. The server's clock runs it, so everyone in the
## car sees the same number.
static func seconds_left(kind: String, which: int, fallback: float) -> float:
	var info := seated(kind, which)
	if info.is_empty():
		return fallback
	return clampf(float(info.get("ends", 0.0)) - ToonNet.now(), 0.0, 30.0 if BOSSES.has(kind) else 15.0)


## The floor this player stands on, as {kind, which, layout, floor}.
static func here() -> Dictionary:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.current_scene == null:
		return {}
	return _at(tree.current_scene.scene_file_path.get_file())


static func _at(file: String) -> Dictionary:
	if file == "cashbot_mint.tscn":
		var ride := load("res://scenes/cog_hq/mint_elevator.gd") as GDScript
		return {"kind": "mint", "which": int(ride.get("mint_id")), "layout": int(ride.get("floor_num")), "floor": 0}
	if file == "lawbot_office.tscn" or file == "bossbot_course.tscn":
		var office := file == "lawbot_office.tscn"
		var run := load("res://scenes/cog_hq/office_run.gd" if office else "res://scenes/cog_hq/course_run.gd") as GDScript
		return {
			"kind": "office" if office else "course",
			"which": int(run.get("office" if office else "course")),
			"layout": int(run.get("layout")),
			"floor": int(run.get("floor")),
		}
	if PROTO_HALLS.has(file):
		return {"kind": "blueprint", "which": PROTO_HALLS.find(file), "layout": 0, "floor": 0}
	var boss := kind_of(file.get_basename())
	if BOSSES.has(boss):
		return {"kind": boss, "which": 0, "layout": 0, "floor": 0}
	return {}


## Which boss this lobby's elevator goes up to.
static func boss_of_lobby(file: String) -> String:
	for kind in BOSSES:
		if String(KINDS[kind]["lobby"]) == file:
			return kind
	return ""


## What the server last said about this group's boss.
static func boss_channel(channel: String) -> Dictionary:
	var found := slug()
	return ToonNet.latest("%s:%s" % [channel, found]) if found != "" else {}


## Everyone in this boss room.
static func boss_peers() -> Array[int]:
	var found: Array[int] = []
	for peer in boss_channel("boss").get("peers", []):
		found.append(int(peer))
	if not found.has(ToonNet.peer_id()):
		found.append(ToonNet.peer_id())
	found.sort()
	return found


## True for the one game that moves the goons, lawyers and diners.
static func leading_boss() -> bool:
	return not ToonNet.networked() or int(boss_channel("boss").get("lead", 0)) == ToonNet.peer_id()


## The other Toons' bodies in this room.
static func others(host: Node) -> Array[ToonActor]:
	var found: Array[ToonActor] = []
	var toon := host.get_node_or_null("PlaygroundToon") if host != null else null
	var remotes: Variant = toon.get("_remotes") if toon != null else null
	if is_instance_valid(remotes):
		found = (remotes as RemoteToons).people()
	return found


static func _slug_at(at: Dictionary) -> String:
	if at.is_empty():
		return ""
	var info := mine()
	if int(info.get("trip", 0)) <= 0:
		return ""
	for key: String in ["kind", "which", "layout"]:
		if str(info.get(key, "")) != str(at[key]):
			return ""
	return "%s:%d:%d" % [KINDS[at["kind"]]["slug"], int(info["trip"]), int(at["floor"])]


## "" until the server knows this player is here.
static func slug() -> String:
	return _slug_at(here())


## Two groups in the same kind of building are not in the same place.
static func place_key(path: String) -> String:
	var file := path.get_file()
	if file == "sellbot_factory.tscn":
		var trip := int((load("res://scenes/cog_hq/factory_elevator.gd") as GDScript).get("trip_id"))
		return "%s?trip=%d" % [path, trip] if trip > 0 else path
	var found := _slug_at(_at(file))
	return "%s?trip=%s" % [path, found] if found != "" else path


static func inside(path: String) -> bool:
	var file := path.get_file()
	return file == "sellbot_factory.tscn" or not _at(file).is_empty()


static func claim() -> void:
	send("claim", here())


## Keeps a room's Cogs on this player's trip. False until the server has them.
static func follow(cogs: Node, delta: float) -> bool:
	var found := slug()
	if found != "" and String(cogs.get("street_slug")) == found:
		return true
	var wait := float(cogs.get_meta("claim_wait", 0.0)) - delta
	if wait <= 0.0:
		wait = 1.0
		claim()
	elif found != "" and ToonNet.latest("suits:%d:%s" % [int(cogs.get("district_id")), found]).has("rows"):
		cogs.set("street_slug", found)
	cogs.set_meta("claim_wait", wait)
	return String(cogs.get("street_slug")) == found and found != ""


## Finished puzzles on this floor.
static func marks() -> Dictionary:
	var found: Variant = ToonNet.latest("facility:%s" % slug()).get("marks", {})
	return found if found is Dictionary else {}


static func mark(key: String, value: Variant) -> void:
	send("mark", {"key": key, "value": value})


## The same seed for everyone on this floor, so the hedges and laser fields match.
## The room may still be opening, so its file comes from the Toon's trip.
static func floor_seed(file: String) -> int:
	var found := _slug_at(_at(file))
	return hash(found) if found != "" else randi()


## The number a Protobot run is made from, or 0 until the server has said.
static func run_number(file: String) -> int:
	return int(mine().get("gift", 0)) if _slug_at(_at(file)) != "" else 0


# What the server keeps.


func _process(delta: float) -> void:
	if not ToonNet.is_authority():
		return
	for id: int in _trips:
		if _trips[id].has("room"):
			_trips[id]["room"].tick(delta)
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 1.0
	_sweep()


func act(peer: int, district: int, action: String, payload: Dictionary) -> void:
	if not ToonNet.is_authority() or peer < 0:
		return
	match action:
		"seat":
			_seat(peer, district, String(payload.get("kind", "")), int(payload.get("which", 0)))
		"unseat":
			drop(peer)
		"claim":
			_claim(peer, district, payload)
		"fight":
			_fight(peer, payload)
		"ready":
			var room: RefCounted = room_of(peer)
			if room != null:
				room.ready(peer, String(payload.get("phase", "")), int(payload.get("seen", 0)))
		"open":
			var room: RefCounted = room_of(peer)
			if room != null:
				room.open(peer, payload)
		"skip":
			var room: RefCounted = room_of(peer)
			if room != null:
				room.skip(peer, String(payload.get("scene", "")), bool(payload.get("done", false)))
		"lever":
			var room: RefCounted = room_of(peer)
			if room != null:
				room.crd_pull(int(payload.get("machine", -1)), int(payload.get("lever", -1)))
		"splash":
			var room: RefCounted = room_of(peer)
			if room != null:
				room.crd_splash(peer, int(payload.get("color", 0)))
		"flask":
			var room: RefCounted = room_of(peer)
			if room != null:
				room.crd_flask(peer, int(payload.get("color", 0)), int(payload.get("toss", 0)))
		"mark":
			_mark(peer, String(payload.get("key", "")), payload.get("value", true))
		"cell":
			_cell(peer, int(payload.get("piece", -1)), int(payload.get("cell", -1)), bool(payload.get("reveal", false)))


## The boss room this player is in, or null.
func room_of(peer: int) -> RefCounted:
	return (_trips.get(int(_peer.get(peer, 0)), {}) as Dictionary).get("room")


func drop(peer: int) -> void:
	var id := int(_peer.get(peer, 0))
	if id <= 0:
		return
	_peer.erase(peer)
	ToonNet.publish("facility-self:%d" % peer, {})
	var trip: Dictionary = _trips.get(id, {})
	if trip.is_empty():
		return
	(trip["peers"] as Dictionary).erase(peer)
	if trip.has("room"):
		trip["room"].leave(peer)
	if not (trip["peers"] as Dictionary).is_empty():
		_tell_riders(trip, id)
		return
	if trip.has("room"):
		trip["room"].close()
	for floor_num: int in trip["floors"]:
		var named := _name(id, floor_num)
		ToonNet.publish("suits:%d:%s" % [int(trip["district"]), named], {"rows": []})
		ToonNet.publish("facility:%s" % named, {})
	_trips.erase(id)
	for key: String in _cars.keys():
		if int(_cars[key]["trip"]) == id:
			_cars.erase(key)


func ensure(named: String) -> void:
	if not _floor(named).is_empty():
		_publish(named)


func rows(named: String) -> Array:
	return _floor(named).get("rows", [])


func dismiss(named: String, cog_id: int) -> void:
	var the_floor := _floor(named)
	if the_floor.is_empty():
		return
	var kept: Array = []
	for row: Dictionary in the_floor["rows"]:
		if int(row["do_id"]) != cog_id:
			kept.append(row)
		elif kind_of(named) == "mint" and bool(row["cog"].get("boss", false)):
			(the_floor["marks"] as Dictionary)["won"] = ToonNet.now()
	the_floor["rows"] = kept
	_publish(named)


func _seat(peer: int, district: int, kind: String, which: int) -> void:
	if not KINDS.has(kind) or _layouts(kind, which).is_empty():
		return
	drop(peer)
	var key := "%d:%s:%d:%d" % [district, kind, which, _group_token(peer, kind)]
	var car: Dictionary = _cars.get(key, {})
	var trip: Dictionary = _trips.get(int(car.get("trip", 0)), {})
	if trip.is_empty() or float(trip["ends"]) - ToonNet.now() < _LATE or (trip["peers"] as Dictionary).size() >= (_BOSS_MAX if BOSSES.has(kind) else _MAX):
		var picks := _layouts(kind, which)
		var layout := picks[randi() % picks.size()]
		if kind == "mint":
			layout = _MINTS.pick()
		elif kind == "office":
			layout = _OFFICES.pick(which)
		elif kind == "course":
			layout = _COURSES.pick(which)
		var id := _open(district, kind, which, layout)
		_trips[id]["ends"] = ToonNet.now() + (_LONG_BOARD if BOSSES.has(kind) else _BOARD)
		_trips[id]["group"] = _group_token(peer, kind)
		_cars[key] = {"trip": id}
		car = _cars[key]
	_join(peer, int(car["trip"]))


## A Boarding Group stays together, whoever else is standing in the car.
func _group_token(peer: int, kind: String) -> int:
	var party := get_node_or_null("../BoardingParty")
	if party == null:
		return 0
	var group: Dictionary = party.call("_group_of", peer)
	if String(group.get("zone", "")) != String(KINDS[kind]["lobby"]) or not (group.get("members", []) as Array).has(peer):
		return 0
	return int(group.get("ride", 0))


## True while this toon sits in the car its group called, with time left to join it.
func waiting(peer: int, token: int) -> bool:
	var trip: Dictionary = _trips.get(int(_peer.get(peer, 0)), {})
	if token <= 0 or trip.is_empty() or int(trip.get("group", 0)) != token:
		return false
	return int(trip["peers"][peer]["floor"]) < 0 and float(trip["ends"]) - ToonNet.now() >= _LATE


func _claim(peer: int, district: int, at: Dictionary) -> void:
	var kind := String(at.get("kind", ""))
	var which := int(at.get("which", 0))
	var layout := int(at.get("layout", 0))
	var floor_num := int(at.get("floor", 0))
	if not KINDS.has(kind) or not _has_layout(kind, which, layout) or not _has_floor(kind, which, layout, floor_num):
		return
	var trip: Dictionary = _trips.get(int(_peer.get(peer, 0)), {})
	if trip.is_empty() or String(trip["kind"]) != kind or int(trip["which"]) != which or int(trip["layout"]) != layout:
		drop(peer)
		_join(peer, _open(district, kind, which, layout))
		trip = _trips[int(_peer[peer])]
	trip["peers"][peer]["floor"] = floor_num
	if not (trip["floors"] as Dictionary).has(floor_num):
		trip["floors"][floor_num] = {"rows": _roll(trip, floor_num), "marks": {}}
	_publish(_name(int(_peer[peer]), floor_num))


func _open(district: int, kind: String, which: int, layout: int) -> int:
	var id := _next
	_next += 1
	_trips[id] = {
		"district": district, "kind": kind, "which": which, "layout": layout,
		"ends": ToonNet.now(), "peers": {}, "floors": {}, "gift": randi_range(1, 1000000),
	}
	if BOSSES.has(kind):
		var room := _ROOM.new()
		room.setup(kind, _name(id, 0), _trips[id], get_node("../StreetFights"))
		_trips[id]["room"] = room
	return id


func _join(peer: int, id: int) -> void:
	var trip: Dictionary = _trips[id]
	_peer[peer] = id
	trip["peers"][peer] = {"floor": -1, "since": ToonNet.now(), "seen": false, "seq": _next_seq, "spot": _free_spot(trip, peer)}
	_next_seq += 1
	_tell_riders(trip, id)


## The first place nobody else in the car is standing in.
func _free_spot(trip: Dictionary, peer: int) -> int:
	var taken: Array[int] = []
	for other: int in (trip["peers"] as Dictionary).keys():
		if other != peer:
			taken.append(int(trip["peers"][other].get("spot", 0)))
	for place in 8:
		if not taken.has(place):
			return place
	return 0


## Everyone in the car hears who else is, and the number a boss's prize is drawn from.
## A Protobot run is made from that number too.
func _tell_riders(trip: Dictionary, id: int) -> void:
	var riders: Array = (trip["peers"] as Dictionary).keys()
	riders.sort()
	for peer: int in riders:
		_tell(trip, id, peer, riders)


func _tell(trip: Dictionary, id: int, peer: int, riders: Array) -> void:
	ToonNet.publish("facility-self:%d" % peer, {
		"trip": id, "kind": trip["kind"], "which": trip["which"], "layout": trip["layout"],
		"ends": trip["ends"], "seq": trip["peers"][peer]["seq"], "spot": int(trip["peers"][peer].get("spot", 0)), "riders": riders, "gift": trip["gift"],
	})


## Anyone who has gone somewhere else is off the trip.
func _sweep() -> void:
	for peer: int in _peer.keys():
		var trip: Dictionary = _trips.get(int(_peer[peer]), {})
		if trip.is_empty():
			_peer.erase(peer)
			continue
		var card := ToonNet.latest("toon:%d" % peer)
		var file := String(card.get("place", "")).get_slice("?", 0).get_file()
		if file == "":
			continue
		var rider: Dictionary = trip["peers"][peer]
		if file == String(KINDS[trip["kind"]]["slug"]) + ".tscn":
			rider["seen"] = true
		elif bool(rider["seen"]) or ToonNet.now() - float(rider["since"]) > _LOADING:
			drop(peer)


func _fight(peer: int, payload: Dictionary) -> void:
	var named := _standing(peer)
	var the_floor := _floor(named)
	var fights := get_node_or_null("../StreetFights")
	if the_floor.is_empty() or fights == null:
		return
	var cog_id := int(payload.get("cog", 0))
	if bool(fights.call("join_fight", int(_trips[int(_peer[peer])]["district"]), named, cog_id, peer, String(payload.get("name", "Toon")), int(payload.get("hp", 1)), int(payload.get("max", 1)))):
		return
	var lead: Dictionary = {}
	for row: Dictionary in the_floor["rows"]:
		if int(row["do_id"]) == cog_id:
			lead = row
	if lead.is_empty() or bool(lead["cog"].get("hidden", false)):
		return
	var the_waiting: Array = []
	var others_left := false
	for row: Dictionary in the_floor["rows"]:
		if int(row["cog"].get("cell", -1)) == int(lead["cog"].get("cell", -1)) and not row["cog"].has("tube"):
			others_left = true
	if others_left and lead["cog"].has("tube"):
		return
	var origin: Vector3 = payload.get("at", Vector3.ZERO)
	var spec: Dictionary = lead["cog"]
	var spots := _spots(payload.get("spots", []), origin)
	var group: Array = [_battle_cog(lead, spots.get(cog_id, origin))]
	for row: Dictionary in the_floor["rows"]:
		var other: Dictionary = row["cog"]
		if group.size() >= 4 and not other.has("tube"):
			continue
		if int(row["do_id"]) == cog_id or bool(other.get("hidden", false)):
			continue
		if int(other.get("piece", -1)) != int(spec.get("piece", -1)) or int(other.get("cell", -1)) != int(spec.get("cell", -1)):
			continue
		if bool(fights.call("cog_paused", int(row["do_id"]))):
			continue
		if other.has("tube") and others_left:
			var later := _battle_cog(row, spots.get(int(row["do_id"]), origin))
			later["join"] = 0
			the_waiting.append(later)
		else:
			group.append(_battle_cog(row, spots.get(int(row["do_id"]), origin)))
	for each: Dictionary in group:
		# The Lineup: the group picked this one out.
		each["stunned"] = bool((the_floor["marks"] as Dictionary).get("stun:%d" % int(each["id"]), false))
	if not others_left:
		# Only the ones from the tubes are left, so beating them wins the place.
		group[0]["boss"] = true
	var trip: Dictionary = _trips[int(_peer[peer])]
	var kind := String(trip["kind"])
	var which := int(trip["which"])
	var floor_num := int(trip["peers"][peer]["floor"])
	fights.call("open_group", int(trip["district"]), named, group, peer, String(payload.get("name", "Toon")),
		int(payload.get("hp", 1)), int(payload.get("max", 1)), origin, float(payload.get("yaw", 0.0)),
		which if kind == "mint" else 0,
		{"kind": kind, "which": which, "floor": floor_num}, the_waiting)


## Cog id to where it stands, leaving out anything that is not near the fight.
func _spots(sent: Variant, origin: Vector3) -> Dictionary:
	var found: Dictionary = {}
	if not sent is Array:
		return found
	for item: Variant in (sent as Array).slice(0, 8):
		if not item is Array or (item as Array).size() != 2 or not item[0] is int or not item[1] is Vector3:
			continue
		var the_spot: Vector3 = item[1]
		if the_spot.is_finite() and the_spot.distance_to(origin) < 40.0:
			found[item[0]] = the_spot
	return found


func _battle_cog(row: Dictionary, origin: Vector3) -> Dictionary:
	var spec: Dictionary = row["cog"]
	var the_spot: Array = [origin.x, origin.y, origin.z]
	# DistributedLevelBattle face-off walks each mint suit from its own getPos.
	# Office and course suits are placed by their room, which the server has not
	# built. The player who starts the fight says where they stand.
	if not spec.has("piece") and spec.get("pos", []) is Array and (spec["pos"] as Array).size() >= 3:
		the_spot = spec["pos"]
	return {
		"id": int(row["do_id"]),
		"code": String(spec.get("code", "")),
		"name": String(spec.get("name", "Cog")),
		"level": int(spec.get("level", 1)),
		"dept": String(spec.get("dept", "c")),
		"body": String(spec.get("body", "c")),
		"height": float(spec.get("height", 4.0)),
		"skeleton": bool(spec.get("skeleton", false)),
		"boss": int(spec.get("boss", 0)) == 1,
		"outfit": String(spec.get("outfit", "")),
		"revives": int(spec.get("revives", 0)),
		"version": int(spec.get("version", 0)),
		"titled": spec.has("size"),
		"laser": bool(spec.get("laser", false)),
		"beam": int(spec.get("beam", 0)),
		"waiter": bool(spec.get("waiter", false)),
		"virtual": bool(spec.get("virtual", false)),
		"pos": the_spot,
	}


func _mark(peer: int, key: String, value: Variant) -> void:
	var named := _standing(peer)
	var the_floor := _floor(named)
	if the_floor.is_empty() or key == "" or key == "won":
		return
	if key.begins_with(HELPED):
		# It stays down for the whole trip, and remembers who pressed it first.
		if (the_floor["marks"] as Dictionary).has(key):
			return
		value = peer
	(the_floor["marks"] as Dictionary)[key] = value
	_publish_marks(named)


## A laser field that is beaten sends its Cogs home. One that is tripped lets
## them out, and those are virtual: they pay no jury notices.
func _cell(peer: int, piece: int, cell: int, reveal: bool) -> void:
	var named := _standing(peer)
	var the_floor := _floor(named)
	if the_floor.is_empty():
		return
	var kept: Array = []
	for row: Dictionary in the_floor["rows"]:
		var spec: Dictionary = row["cog"]
		if int(spec.get("piece", -1)) == piece and int(spec.get("cell", -2)) == cell:
			if not reveal:
				if bool(spec.get("hidden", false)):
					continue
			elif bool(spec.get("hidden", false)):
				spec["hidden"] = false
				spec["virtual"] = true
		kept.append(row)
	the_floor["rows"] = kept
	_publish(named)


func _name(id: int, floor_num: int) -> String:
	var trip: Dictionary = _trips.get(id, {})
	return "%s:%d:%d" % [KINDS[trip["kind"]]["slug"], id, floor_num] if not trip.is_empty() else ""


func _standing(peer: int) -> String:
	var id := int(_peer.get(peer, 0))
	if not _trips.has(id):
		return ""
	return _name(id, int(_trips[id]["peers"][peer]["floor"]))


func _floor(named: String) -> Dictionary:
	var trip: Dictionary = _trips.get(int(named.get_slice(":", 1)), {}) if named.contains(":") else {}
	if trip.is_empty():
		return {}
	return (trip["floors"] as Dictionary).get(int(named.get_slice(":", 2)), {})


func _publish(named: String) -> void:
	var trip: Dictionary = _trips[int(named.get_slice(":", 1))]
	ToonNet.publish("suits:%d:%s" % [int(trip["district"]), named], {"rows": _floor(named)["rows"]})
	_publish_marks(named)


func _publish_marks(named: String) -> void:
	ToonNet.publish("facility:%s" % named, {"marks": _floor(named)["marks"]})


func _layouts(kind: String, which: int) -> Array[int]:
	var found: Array[int] = []
	if BOSSES.has(kind) or kind == "blueprint":
		if which == 0 or (kind == "blueprint" and which > 0 and which < PROTO_HALLS.size()):
			found.append(0)
	elif kind == "mint":
		if which in [12500, 12600, 12700, 12800]:
			for index in 20:
				found.append(index)
	elif kind == "shaft":
		# The elevator under the cabin: 0 goes down and 1 comes up. Nothing is made for it.
		if which == 0 or which == 1:
			found.append(0)
	elif which >= 0 and which < 4:
		for index in 3:
			found.append(which * 3 + index)
	return found


## A mint floor, an office run or a course is made from its number, so any number will do.
func _has_layout(kind: String, which: int, layout: int) -> bool:
	var known := _layouts(kind, which)
	if kind == "office":
		return not known.is_empty() and _OFFICES.is_layout(which, layout)
	if kind == "course":
		return not known.is_empty() and _COURSES.is_layout(which, layout)
	return not known.is_empty() and _MINTS.is_floor(layout) if kind == "mint" else known.has(layout)


func _plan(kind: String, which: int, layout: int, floor_num: int) -> Dictionary:
	if kind == "office":
		return _OFFICE_RUN.plan(which, layout, floor_num)
	return _COURSE_RUN.plan(which, layout, floor_num)


func _has_floor(kind: String, which: int, layout: int, floor_num: int) -> bool:
	return floor_num == 0 if kind == "mint" or kind == "blueprint" or BOSSES.has(kind) else not _plan(kind, which, layout, floor_num).is_empty()


func _roll(trip: Dictionary, floor_num: int) -> Array:
	var kind := String(trip["kind"])
	var toons := (trip["peers"] as Dictionary).size()
	var made: Array = []
	if BOSSES.has(kind):
		return made
	if kind == "mint":
		made = get_node("../MintBoard").call("roll", int(trip["which"]), int(trip["layout"]), toons)
	elif kind == "blueprint":
		made = _PROTOBOTS.roll(toons, int(trip["which"]), int(trip["gift"]))
	else:
		made = get_node("../OfficeBoard" if kind == "office" else "../CourseBoard").call("roll", _plan(kind, int(trip["which"]), int(trip["layout"]), floor_num), toons)
	for row: Dictionary in made:
		row["do_id"] = _next_cog
		_next_cog += 1
	return made
