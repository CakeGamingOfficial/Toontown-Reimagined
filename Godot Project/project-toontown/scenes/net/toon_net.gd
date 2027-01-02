extends Node
class_name ToonNet

## One district AI, the way ToontownAIRepository hosts a shard. Offline play is
## that AI and the client in the same process. ~district host opens an ENet
## server so other players can join. Clients apply published state. They do
## not roll cogs, battles, or the trolley game.
##
## A headless launch, or --server after --, is a dedicated district. It listens
## on UDP and does not take a player slot. Windows clients use Connect.
##
## The launcher passes --solo, --host, or --join. With none of those, play
## stays on this computer. The game does not ask again.
##
## districts.json is the list of AI processes this server stands in for.
## Welcome Valley is district 0, inside whichever shard you entered it from.
## Quiet is 399 toons or fewer, Ideal is 599, and a fuller district is closed.

signal districts_changed
signal district_rejected(reason: String)
## The seat this client asked for. Population updates do not emit this.
signal district_seated(id: int)
signal state_changed(channel: String)
## Something a Toon on the same estate asked for, such as petting a doodle.
signal home_note(from: int, kind: String, state: Dictionary)

const WELCOME_VALLEY := 0
const LOW_POP := 399
const MID_POP := 599
const _PORT := 4343
const _TROLLEY: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 100]
## MinigameCreatorAI deals every game to two toons or more. One toon never draws Race, Tag,
## Match Minnie, or Ice.
## Photo Fun is 16. It is dealt with the other games.
const _TROLLEY_ONE: Array[int] = [2, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16]
const _TROLLEY_TWO: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]
const _TROLLEY_MANY: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]
## Trolley Tracks Thursdays play six rounds in a row. Rounds 0, 2 and 4 are Trolley Tracks,
## and rounds 1, 3 and 5 are the game of the tunnel it reached.
const LAST_TRACK_ROUND := 5
const TRACK_VOTES := 5
const _TRACKS := 100
## The countdown, then the car driving off and coming back empty. Nobody boards during the last two.
const TROLLEY_LEAVES_MS := 5000
const TROLLEY_RETURNS_MS := 2000
const _TROLLEY_COUNT_MS := 10000
const _CONFIG := "res://scenes/net/districts.json"
const _TOON := preload("res://scenes/playgrounds/playground_toon.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _PICNIC := preload("res://scenes/playgrounds/picnic_match.gd")

var _districts: Array[Dictionary] = []
var _here := 1
var _parent := 1
var _welcome := false
var _role := "offline"
var _states: Dictionary = {}
## Which street's Cogs each player is sent. The server keeps one per player, and
## a client remembers the one it asked for.
var _street_watch: Dictionary = {}
var _watching := ""
var _street_sent: Dictionary = {}
const _STREET_STEP := "step:"
const _WIRE := preload("res://scenes/net/toon_wire.gd")
var _wire := _WIRE.new()
var _peers: Dictionary = {}
## Peer id to the toon's permanent avId. The bank row outlives the connection.
var _avatars: Dictionary = {}
var _silence_keep := false
## What this player's claims said, oldest first, until the district answers them.
var _claims_sent: Array[Dictionary] = []
const _BANK := preload("res://scenes/net/toon_bank.gd")
const _BOOSTS := preload("res://scenes/quests/toon_boosts.gd")
const _LIGHT := preload("res://scenes/net/status_light.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
var _next_id := 1
var _port := _PORT
var _dedicated := false
var _puppet_root: Node3D
var _toon_spawner: MultiplayerSpawner
var _toon_puppets: Dictionary = {}
## solo, host, or join when the playtest launcher started this process.
var _launch := ""
var _launch_error := ""
var _launch_joined := false
var _status := ""
## RequestMinigame, keyed by the peer who typed ~mg. 0 is the offline player.
var _trolley_for: Dictionary = {}
var _rides_dealt := 0
var _game_log: Array = []
var _game_log_stamp := 0
var _last_address := ""
var _last_port := 0
var _boot_code := 0
var _voluntary := false
var _lost := false
var _rejoining := false
var _suppress_drop := false
var _reset_told := false
var _shutdown_started := false
var _stop_file := ""
var _stop_wait := 0.0
## tt-server.sh leaves one line in the first file, and reads the answer in the
## second once the first is gone.
const _ORDER := "user://server_command.txt"
const _ANSWER := "user://server_reply.txt"
## The longest message tt say shows.
const _SAY_MOST := 200
## Not one of the original boot codes. An older game shows its lost-connection text.
const _BOOT_KICKED := 1001
const BOOT_OUTDATED := 1002
const BOOT_MISMATCH := 1003
var _order_wait := 0.0
## When each player's Toon last reported in, for the ones whose game has crashed.
var _heard: Dictionary = {}
var _silence_wait := 0.0
const _SILENCE := 10000
## This game's own Toon as the server last heard of them, and when.
var _own_card: Dictionary = {}
var _own_at := 0
## The trolley's rules and prize screens, its race and the kart races have no walking Toon to
## report in. This often, the game says for them that they are still here.
const _STILL_HERE := 2000
const _SEE_OFF_TIME := 4.2
## Already on the way in or out, or riding the trolley, where a Toon says nothing for minutes.
const _QUIET_ANIMS: Array[String] = ["teleport", "arrival", "sit"]
## Host unix minus this machine's unix, and the host's local offset from UTC.
var _clock_skew := 0.0
var _clock_zone := 0.0
var _clock_known := false
var _clock_wait := 0.0
## Half the round trip of the sample currently in use. A late packet is wider
## than this and must not drag the clock backward.
var _clock_uncertainty := 30.0
var _clock_age := 0.0
var _notice: Node
static var _lan_lines: PackedStringArray = PackedStringArray()
static var _lan_ready := false
static var _lan_started := false


func _ready() -> void:
	# A host has to tell clients the district is closing before the window goes.
	get_tree().auto_accept_quit = false
	_load_config()
	_apply_server_args()
	_recount()
	var script := load("res://scenes/net/disconnect_notice.gd") as GDScript
	_notice = script.new() as Node
	_notice.name = "DisconnectNotice"
	add_child(_notice)
	# Both ends need it under this name for the party calls to find each other.
	var parties := (load("res://scenes/parties/party_board.gd") as GDScript).new() as Node
	parties.name = "PartyBoard"
	add_child(parties)
	_notice.connect("retry_connect", _retry_connect)
	_notice.connect("leave_game", _leave_after_drop)
	var window := get_tree().root
	if window != null and not window.close_requested.is_connected(_request_shutdown):
		window.close_requested.connect(_request_shutdown)
	var link := multiplayer
	link.peer_connected.connect(_on_peer)
	link.peer_disconnected.connect(_on_peer_gone)
	link.connected_to_server.connect(_on_connected)
	link.connection_failed.connect(_on_failed)
	link.server_disconnected.connect(_on_dropped)
	if _wants_dedicated():
		_become_dedicated()
	else:
		_warm_lan()
		_apply_launch_args()
	if is_authority():
		_HOLIDAYS.tick_county(0.0)
	_ready_toon_spawner()


static func live() -> ToonNet:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	return tree.root.get_node_or_null("ToonNetwork") as ToonNet


## The host's UTC clock. Offline play uses this machine. Clients follow the
## host, measured from the middle of a round trip so a slow packet is not
## counted as the server being behind.
static func now() -> float:
	var local := Time.get_unix_time_from_system()
	var net := live()
	if net == null or net._role != "client" or not net._clock_known:
		return local
	return local + net._clock_skew


## Wall clock for Toontown Time. Clients show the host's hour, not their own zone.
static func clock() -> Dictionary:
	var net := live()
	if net == null or net._role != "client" or not net._clock_known:
		return Time.get_datetime_dict_from_system()
	return Time.get_datetime_dict_from_unix_time(int(now() + net._clock_zone))


static func is_authority() -> bool:
	var net := live()
	if net == null:
		return true
	# The lost-connection dialog is up. This process must not plan the district.
	if net._lost:
		return false
	return net._role != "client"


## False on a dedicated server, and while the lost-connection dialog is up.
static func playing() -> bool:
	var net := live()
	return net == null or not (net._dedicated or net._lost or net._rejoining)


static func networked() -> bool:
	var net := live()
	return net != null and net._role != "offline"


## Join has been requested and the server has not answered yet.
static func launch_waiting() -> bool:
	var net := live()
	return net != null and net._launch == "join" and not net._launch_joined


static func launch_target() -> String:
	var net := live()
	if net == null:
		return ""
	return "%s:%d" % [net._last_address, net._last_port]


static func launch_error() -> String:
	var net := live()
	if net == null:
		return ""
	return net._launch_error


static func clear_launch_error() -> void:
	var net := live()
	if net != null:
		net._launch_error = ""


## Round trip to the district, in milliseconds. -1 offline, -2 when this
## process is the host and nobody else is connected yet.
static func ping_ms() -> int:
	var net := live()
	if net == null or net.multiplayer.multiplayer_peer == null or net._role == "offline":
		return -1
	var link := net.multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if link == null:
		return -1
	if net.multiplayer.is_server():
		var worst := -2
		for id in net.multiplayer.get_peers():
			var remote := link.get_peer(int(id))
			if remote == null:
				continue
			worst = maxi(worst, int(remote.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
		return worst
	var server := link.get_peer(1)
	if server == null:
		return -1
	return int(server.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))


static func is_welcome() -> bool:
	var net := live()
	return net != null and net._welcome


static func district_id() -> int:
	var net := live()
	if net == null:
		return 1
	if net._welcome:
		return WELCOME_VALLEY
	return net._here


static func name_of(id: int) -> String:
	var net := live()
	if net == null:
		return ""
	return net._name_of(id)


## Every district's number. Welcome Valley is not one of them.
static func district_ids() -> Array[int]:
	var ids: Array[int] = []
	var net := live()
	if net != null:
		for row in net._districts:
			ids.append(int(row["id"]))
	return ids


static func id_named(the_district_name: String) -> int:
	var net := live()
	if net == null:
		return -1
	var wanted := the_district_name.strip_edges().to_lower()
	for row in net._districts:
		if String(row["name"]).to_lower() == wanted:
			return int(row["id"])
	return -1


static func district_name() -> String:
	var net := live()
	if net == null:
		return "Sillyville"
	return net._seat_name()


static func next_id() -> int:
	var net := live()
	if net == null:
		return 1
	net._next_id += 1
	return net._next_id


## Saved Cogs keep their numbers. New ones have to start after the highest.
static func skip_ids(highest: int) -> void:
	var net := live()
	if net != null:
		net._next_id = maxi(net._next_id, highest)


static func peer_id() -> int:
	var net := live()
	if net == null or net._role == "offline":
		return 1
	return net.multiplayer.get_unique_id()


static func online() -> bool:
	var net := live()
	return net != null and net._role != "offline"


static func picnic_act(table: int, action: String, payload: Dictionary) -> void:
	var net := live()
	if net == null or net._role == "offline":
		return
	if is_authority():
		net._picnic(net._self_peer(), table, action, payload)
		return
	if net._role == "client":
		net._picnic_act.rpc_id(1, table, action, payload)


## True while another player is on this street.
static func street_watched(channel: String) -> bool:
	var net := live()
	return net != null and net._street_watch.values().has(channel)


static func publish(channel: String, state: Dictionary) -> void:
	var net := live()
	if net == null or not is_authority():
		return
	net._store(channel, state)


## Takes a channel away from everyone.
static func forget(channel: String) -> void:
	var net := live()
	if net == null or not is_authority() or not net._states.has(channel):
		return
	net._states.erase(channel)
	net.state_changed.emit(channel)
	if net._role == "host":
		net._clear_state.rpc(channel)


## A client owns its own toon. The district AI relays that pose to everyone else.
## The running holiday list. The district keeps one copy and sends it to everyone.
static func share_holidays(ids: Array) -> void:
	var net := live()
	if net == null or net._role == "offline":
		return
	var clean: Array = []
	for item in ids:
		clean.append(int(item))
	var state := {"ids": clean}
	if is_authority():
		net._store("holidays", state)
		_HOLIDAYS.save_holidays()
		return
	net._states["holidays"] = state
	net.state_changed.emit("holidays")
	net._set_holidays.rpc_id(1, clean)


## SuitInvasionManager for the district. One record, sent to every player.
## Offline play stores it too, so Reload can bring the same invasion back. Only the server
## changes it. A player's game asks with ask_invasion.
static func share_invasion(state: Dictionary) -> void:
	var net := live()
	if net != null and is_authority():
		net._store("invasion", net._pack(state) as Dictionary)


## Asks the server to start or stop an invasion in a district.
static func ask_invasion(district: int, wish: Dictionary) -> void:
	var net := live()
	if net != null and net._role == "client":
		net._ask_invasion.rpc_id(1, district, net._pack(wish) as Dictionary)


## Corporate County's invasion. Separate from a ~invasion on the other districts.
static func share_county(state: Dictionary) -> void:
	var net := live()
	if net != null and is_authority():
		net._store("county", net._pack(state) as Dictionary)


static func submit(channel: String, state: Dictionary) -> void:
	var net := live()
	if net == null or net._role == "offline":
		return
	var packed := net._pack(state) as Dictionary
	if net._role == "client":
		net._own_card = packed
		net._own_at = Time.get_ticks_msec()
		if not net._states.has(_WIRE.CHANNEL):
			net._submit_state.rpc_id(1, channel, packed)
			return
		var out: Array = net._wire.outgoing(packed)
		if not out.is_empty():
			net._submit_state.rpc_id(1, out[0], out[1])
		return
	net._store(channel, packed)


## Developer edits that the district has to agree on: gag stats, the cog
## catalog, street and invasion rules, a boss phase, and the queued
## fireworks show. The host stores the record and sends it to everyone,
## the same way a holiday does.
static func share_dev(kind: String, state: Dictionary) -> void:
	var net := live()
	if net == null or net._role == "offline":
		return
	var packed := net._pack(state) as Dictionary
	if is_authority():
		net._store("dev:" + kind, packed)
		return
	if net._role == "client":
		net._share_dev.rpc_id(1, kind, packed)


static func minigolf_act(kind: String, a: int, b: float, c: float) -> void:
	var net := live()
	if net == null:
		return
	if is_authority():
		MiniGolf.act(peer_id(), kind, a, b, c)
		return
	if net._role == "client":
		net._minigolf_act.rpc_id(1, kind, a, b, c)


static func _tell_race(peer: int, kind: String, state: Dictionary) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var bus := tree.root.get_node_or_null("RaceBus")
	if bus != null and bus.has_method("take"):
		bus.call("take", peer, kind, state)


static func race_act(kind: String, state: Dictionary) -> void:
	var net := live()
	if net == null:
		return
	if is_authority():
		_tell_race(peer_id(), kind, state)
		return
	if net._role == "client":
		net._race_act.rpc_id(1, kind, state)


## What this Toon's estate looks like, for the friends who visit it. An empty
## card means the owner is out.
static func share_home(state: Dictionary) -> void:
	var net := live()
	if net == null or net._role == "offline":
		return
	var packed := net._pack(state) as Dictionary
	if is_authority():
		net._keep_home(peer_id(), packed)
	elif net._role == "client":
		net._share_home.rpc_id(1, packed)


## Asks another player's game for something at the estate both are on.
static func home_act(peer: int, kind: String, state: Dictionary = {}) -> void:
	var net := live()
	if net == null or net._role == "offline" or peer <= 0:
		return
	if is_authority():
		net._pass_home_act(peer_id(), peer, kind, state)
	elif net._role == "client":
		net._home_act.rpc_id(1, peer, kind, state)


static func channels(prefix: String) -> PackedStringArray:
	var found := PackedStringArray()
	var net := live()
	if net == null:
		return found
	for key in net._states.keys():
		var channel := String(key)
		if channel.begins_with(prefix):
			found.append(channel)
	return found


static func latest(channel: String) -> Dictionary:
	var net := live()
	if net == null:
		return {}
	var found: Variant = net._states.get(channel, {})
	if found is Dictionary:
		return found
	return {}


static func where_text() -> String:
	var net := live()
	if net == null:
		return "You are currently in the \"Sillyville\" District."
	return net._where_text()


static func roster_text() -> String:
	var net := live()
	if net == null:
		return ""
	return net._roster_text()


static func join_named(the_district_name: String) -> String:
	var net := live()
	if net == null:
		return "Districts are not running."
	return net._join_named(the_district_name)


static func district_rows() -> Array[Dictionary]:
	var net := live()
	if net == null:
		return []
	var copy: Array[Dictionary] = []
	for row in net._sorted():
		copy.append(row.duplicate())
	return copy


static func population_word(count: int) -> String:
	var net := live()
	if net == null:
		return "Quiet"
	return net._pop_text(count)


static func population_color(count: int) -> Color:
	if count <= LOW_POP:
		return Color(0.4, 0.4, 1.0)
	if count <= MID_POP:
		return Color(0.4, 1.0, 0.4)
	return Color(1.0, 0.4, 0.4)


static func open_district(the_district_name: String) -> String:
	var net := live()
	if net == null:
		return "Districts are not running."
	return net._open_district(the_district_name)


static func is_dedicated() -> bool:
	var net := live()
	return net != null and net._dedicated


static func status_text() -> String:
	var net := live()
	if net == null:
		return ""
	return net._status


static func listen_port() -> int:
	var net := live()
	if net == null:
		return _PORT
	return net._port


static func host_game(port: int) -> String:
	var net := live()
	if net == null:
		return "Districts are not running."
	return net._host_game(port)


static func join_server(address: String, port: int) -> String:
	var net := live()
	if net == null:
		return "Districts are not running."
	return net._join_server(address, port)


static func disconnect_net() -> String:
	var net := live()
	if net == null:
		return "Districts are not running."
	return net._disconnect_net()


static func self_peer() -> int:
	var net := live()
	if net == null or net._role == "offline":
		return 0
	return net.multiplayer.get_unique_id()


static func reserve_trolley(game_id: int) -> void:
	var net := live()
	if net != null:
		net._reserve_trolley(game_id)


static func ask_building(district: int, slug: String, mode: String, plan: Dictionary) -> void:
	var net := live()
	if net != null:
		net._ask_building(district, slug, mode, plan)


static func ask_summon(district: int, slug: String, query: String, level: int, near: Vector3) -> void:
	var net := live()
	if net != null:
		net._ask_summon(district, slug, query, level, near)


static func begin_trolley(avoid: int) -> int:
	var net := live()
	if net == null:
		return 0
	var group := 1
	var party: Array = []
	var ride := load("res://scenes/trolley/trolley_ride.gd") as GDScript
	if ride != null:
		group = clampi(int(ride.players), 1, 4)
		var cards: Variant = ride.riders
		if cards is Array:
			for card in cards as Array:
				if card is Dictionary:
					party.append(int((card as Dictionary).get("peer", 0)))
	if party.is_empty():
		party.append(ToonNet.peer_id())
	return net._begin_trolley(avoid, -1, -1, group, party)


## The game this toon's group is playing. Empty when it is not on a trolley.
static func trolley_row() -> Dictionary:
	var net := live()
	return net.latest(net._ride_of(net.peer_id())) if net != null else {}


## The riders who have not gone home, out of everyone who was dealt in.
static func trolley_left(row: Dictionary) -> Array[int]:
	var left: Array[int] = []
	for rider: int in _ids(row.get("party", [])):
		if not _ids(row.get("gone", [])).has(rider):
			left.append(rider)
	return left


## Play Again. The next game waits until everyone still in the shop has chosen.
static func again_trolley() -> void:
	var net := live()
	if net != null:
		net._again_trolley()


## Going home, so the others stop waiting for this toon.
static func leave_trolley() -> void:
	var net := live()
	if net != null:
		net._leave_trolley()


static func _ids(raw: Variant) -> Array[int]:
	var found: Array[int] = []
	if raw is Array:
		for item: Variant in raw as Array:
			found.append(int(item))
	return found


static func join_trolley_clock(place: String) -> void:
	var net := live()
	if net != null:
		net._join_trolley_clock(place)


static func clear_trolley_clock(place: String) -> void:
	var net := live()
	if net != null:
		net._clear_trolley_clock(place)


static func trolley_clock(place: String) -> int:
	var net := live()
	if net == null:
		return 0
	return net._trolley_clock(place)


static func vote_trolley_skip() -> bool:
	var net := live()
	if net == null:
		return true
	return net._vote_trolley_skip()


static func vote_trolley_ready() -> void:
	var net := live()
	if net != null:
		net._vote_trolley_ready()


## fillSlot. The district keeps the four seats so two toons cannot pick the same one.
static func claim_trolley_seat(place: String) -> int:
	var net := live()
	if net == null:
		return 0
	return net._claim_trolley_seat(place)


static func release_trolley_seat(place: String) -> void:
	var net := live()
	if net != null:
		net._release_trolley_seat(place)


static func trolley_seat(place: String, peer: int) -> int:
	var net := live()
	if net == null:
		return 0 if peer == 1 else -1
	return net._trolley_seat(place, peer)


static func trolley_seat_owner(place: String, index: int) -> int:
	var net := live()
	if net == null:
		return 0
	return net._trolley_seat_owner(place, index)


static func cogdo_act(district: int, slug: String, run_id: int, op: String, suit: int, x: float, y: float, h: float) -> void:
	var net := live()
	if net == null or net._role == "offline":
		return
	if is_authority():
		net._cogdo_act(net._self_peer(), district, slug, run_id, op, suit, x, y, h)
		return
	net._request_cogdo.rpc_id(1, district, slug, run_id, op, suit, x, y, h)


static func finish_trolley(score: int) -> void:
	var net := live()
	if net != null:
		# The party list is peer_id(). Offline _self_peer() is 0, so a score
		# filed under that id never matched and the round stayed open.
		net._finish_trolley(score, _BEANS.pouch(), _BEANS.pouch_limit(), peer_id())


static func request_suits(district: int, slug: String) -> void:
	var net := live()
	if net != null:
		net._request_suits(district, slug)


func _wants_dedicated() -> bool:
	if DisplayServer.get_name() == "headless":
		return true
	for arg in OS.get_cmdline_user_args():
		if arg == "--server":
			return true
	return false


func _apply_server_args() -> void:
	var args := OS.get_cmdline_user_args()
	for index in args.size():
		var arg := String(args[index])
		var port_text := ""
		if arg == "--port" and index + 1 < args.size():
			port_text = String(args[index + 1])
		elif arg.begins_with("--port="):
			port_text = arg.trim_prefix("--port=")
		if port_text.is_valid_int():
			var port := int(port_text)
			if port >= 1 and port <= 65535:
				_port = port
		elif arg == "--stop-file" and index + 1 < args.size():
			_stop_file = String(args[index + 1])
		elif arg.begins_with("--stop-file="):
			_stop_file = arg.trim_prefix("--stop-file=")


## --solo, --host [port], and --join address [port] from the playtest launcher.
func _apply_launch_args() -> void:
	var mode := ""
	var address := ""
	var text := ""
	var port := _port
	var args := OS.get_cmdline_user_args()
	var index := 0
	while index < args.size():
		var arg := String(args[index])
		if arg == "--solo":
			mode = "solo"
		elif arg == "--host":
			mode = "host"
			if index + 1 < args.size() and String(args[index + 1]).is_valid_int():
				port = int(args[index + 1])
				index += 1
		elif arg.begins_with("--host="):
			mode = "host"
			text = arg.trim_prefix("--host=")
			if text.is_valid_int():
				port = int(text)
		elif arg == "--join":
			mode = "join"
			if index + 1 < args.size():
				address = String(args[index + 1])
				index += 1
			if index + 1 < args.size() and String(args[index + 1]).is_valid_int():
				port = int(args[index + 1])
				index += 1
		elif arg.begins_with("--join="):
			mode = "join"
			text = arg.trim_prefix("--join=")
			var colon := text.rfind(":")
			if colon > 0 and text.substr(colon + 1).is_valid_int():
				address = text.substr(0, colon)
				port = int(text.substr(colon + 1))
			else:
				address = text
		index += 1
	if mode == "":
		_launch = "solo"
		return
	if port < 1 or port > 65535:
		_launch_error = "Type a port from 1 to 65535."
		return
	if mode == "solo":
		_launch = "solo"
		return
	if mode == "host":
		var hosted := _host_game(port)
		if not hosted.begins_with("Hosting") and not hosted.begins_with("Already hosting"):
			_launch_error = hosted
			return
		_launch = "host"
		return
	address = address.strip_edges()
	if address == "":
		_launch_error = "Type the host computer's address."
		return
	var joined := _join_server(address, port)
	if not joined.begins_with("Joining"):
		_launch_error = joined
		return
	_launch = "join"


func _become_dedicated() -> void:
	_dedicated = true
	var result := _host_game(_port)
	var names: PackedStringArray = []
	for row in _districts:
		names.append(String(row["name"]))
	if not result.begins_with("Hosting"):
		_status = result
		print(result)
		get_tree().quit(1)
		return
	_status = "Dedicated server listening on UDP port %d.\nDistricts: %s\n%s\nCtrl+C tells connected toons, then stops the server." % [_port, ", ".join(names), _address_block()]
	print(_status)
	var light := _LIGHT.new()
	light.name = "StatusLight"
	add_child(light)
	if not light.open(_port, func() -> int: return _peers.size()):
		print("The launcher can not show how many toons are on, since TCP port %d is taken." % _port)
	# A line left from before this start is an old order.
	if FileAccess.file_exists(_ORDER):
		DirAccess.remove_absolute(_ORDER)


func _process(delta: float) -> void:
	if is_authority():
		_HOLIDAYS.tick_county(delta)
		_tick_picnic()
		_tick_silence(delta)
	_tick_still_here()
	_tick_clock(delta)
	_tick_orders(delta)
	if _stop_file == "" or _shutdown_started:
		return
	_stop_wait -= delta
	if _stop_wait > 0.0:
		return
	_stop_wait = 0.25
	if not FileAccess.file_exists(_stop_file):
		return
	var text := FileAccess.get_file_as_string(_stop_file).strip_edges()
	if text.is_empty():
		return
	_request_shutdown()


func _tick_orders(delta: float) -> void:
	if not _dedicated or _shutdown_started:
		return
	_order_wait -= delta
	if _order_wait > 0.0:
		return
	_order_wait = 0.5
	if not FileAccess.file_exists(_ORDER):
		return
	var line := FileAccess.get_file_as_string(_ORDER).replace("\n", " ").strip_edges().left(600)
	var answer := _follow_order(line.get_slice(" ", 0), line.substr(line.get_slice(" ", 0).length()).strip_edges())
	var file := FileAccess.open(_ANSWER, FileAccess.WRITE)
	if file != null:
		file.store_string(answer + "\n")
		file.close()
	# Last, since its absence is what tells tt the answer is ready.
	DirAccess.remove_absolute(_ORDER)


func _follow_order(verb: String, rest: String) -> String:
	match verb:
		"say":
			var social := ToonSocial.live()
			if social == null or rest == "":
				return "There was nothing to say."
			if rest.length() > _SAY_MOST:
				return "That is too long, so nobody was told. It has %d letters, and %d is the most." % [rest.length(), _SAY_MOST]
			var on := multiplayer.get_peers().size()
			if on == 0:
				return "Nobody is online, so nobody saw it."
			social.announce(rest)
			print("Told everyone: %s" % rest)
			return "Told %d %s: %s" % [on, "player" if on == 1 else "players", rest]
		"players":
			return _roll_call()
		"kick":
			return _kick(rest)
		"invasion":
			return _order_invasion(rest)
		"holiday":
			var told: String = _HOLIDAYS.order(rest)
			print("Holiday order: %s" % told.get_slice("\n", 0))
			return told
		"code":
			return ToonSocial.live().order_code(rest) if ToonSocial.live() != null else "The server is still starting."
		"reports":
			return ToonSocial.live().order_bugs(rest) if ToonSocial.live() != null else "The server is still starting."
	return "The running server does not know that command. Try tt restart after an update."


func _roll_call() -> String:
	if _peers.is_empty():
		return "Nobody is playing."
	var rows: PackedStringArray = []
	for peer: int in _peers:
		var state: Dictionary = _states.get("toon:%d" % peer, {})
		var called := String(state.get("name", "")).strip_edges()
		if called == "":
			called = "Someone picking a toon"
		var where := _district_phrase(int(_peers[peer]))
		var place := String(state.get("place", "")).get_slice("?", 0).get_file().get_basename().capitalize()
		if place != "":
			where = "%s, %s" % [place, where]
		rows.append("%s (%s)" % [called, where])
	rows.sort()
	return "%d playing:\n  %s" % [rows.size(), "\n  ".join(rows)]


func _kick(wanted: String) -> String:
	var key := wanted.strip_edges().to_lower()
	if key == "":
		return "Type the toon's name too."
	var exact: Array[int] = []
	var close: Array[int] = []
	for peer: int in _peers:
		var state: Dictionary = _states.get("toon:%d" % peer, {})
		var called := String(state.get("name", "")).strip_edges().to_lower()
		if called == key:
			exact.append(peer)
		elif called != "" and called.contains(key):
			close.append(peer)
	var found := close if exact.is_empty() else exact
	if found.is_empty():
		return "Nobody online is called %s." % wanted
	if found.size() > 1:
		return "More than one toon matches %s. Type the whole name." % wanted
	var id := found[0]
	var who := _peer_label(id)
	_boot.rpc_id(id, _BOOT_KICKED)
	_drop_after_boot(id)
	print("%s was kicked." % who)
	return "Kicked %s." % who


## toon_social.gd has told this game why.
func turn_away(id: int) -> void:
	print("%s was turned away. Their game is not the right version for this server." % _peer_label(id))
	_drop_after_boot(id)


func was_turned_away(code: int) -> void:
	_boot_code = code
	if _role != "client" or _voluntary:
		return
	_lost = true
	_show_disconnect(code)


## The notice has to arrive before the link goes.
func _drop_after_boot(id: int) -> void:
	await get_tree().create_timer(0.5).timeout
	if multiplayer.multiplayer_peer != null and _peers.has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)


## Takes the same words as ~invasion. "in" picks a district by name. Without it,
## the one with the most toons gets the invasion.
func _order_invasion(rest: String) -> String:
	var words := rest.split(" ", false)
	var target := _busiest_district()
	var cut := words.find("in")
	if cut >= 0:
		var asked := " ".join(words.slice(cut + 1)).to_lower()
		words = words.slice(0, cut)
		target = 0
		var names: PackedStringArray = []
		for row in _districts:
			names.append(String(row["name"]))
			if asked != "" and String(row["name"]).to_lower().begins_with(asked):
				target = int(row["id"])
		if target == 0:
			return "There is no district called that. The districts are %s." % ", ".join(names)
	if words.is_empty():
		return "Say which Cog too, or stop."
	if words[0].to_lower() != "stop":
		words.insert(0, "start")
	# The invasion words act on the district this process sits in.
	var seat := _here
	_here = target
	var answer: String = MagicWords._invasion_word(words)
	_here = seat
	print("Invasion order for %s: %s" % [_name_of(target), answer.replace("\n", " ")])
	return "%s: %s" % [_name_of(target), answer]


func _busiest_district() -> int:
	var counts: Dictionary = {}
	var best := _here
	for peer: int in _peers:
		var id := int(_peers[peer])
		if id == WELCOME_VALLEY:
			continue
		counts[id] = int(counts.get(id, 0)) + 1
		if int(counts[id]) > int(counts.get(best, 0)):
			best = id
	return best


func _address_block() -> String:
	var lines := _gather_lan()
	if lines.is_empty():
		return "No LAN address was found. Clients on this machine can use 127.0.0.1."
	return "Clients connect to:\n" + "\n".join(lines)


## GetAdaptersAddresses can stall for seconds when a VPN adapter is present.
## The game window gathers addresses on a worker so Host never waits on it.
func _warm_lan() -> void:
	if _lan_started:
		return
	_lan_started = true
	WorkerThreadPool.add_task(_read_lan)


func _read_lan() -> void:
	var lines := _gather_lan()
	_store_lan.call_deferred(lines)


func _store_lan(lines: PackedStringArray) -> void:
	_lan_lines = lines
	_lan_ready = true


static func lan_ready() -> bool:
	return _lan_ready


static func lan_lines() -> PackedStringArray:
	return _lan_lines


static func _gather_lan() -> PackedStringArray:
	var lines: PackedStringArray = []
	for raw in IP.get_local_addresses():
		var address := String(raw)
		if address.contains(":") or address.begins_with("127.") or address.begins_with("169.254.") or address == "0.0.0.0":
			continue
		if lines.has(address):
			continue
		lines.append(address)
	return lines


func _load_config() -> void:
	_districts.clear()
	var names: Array[String] = ["Sillyville"]
	if FileAccess.file_exists(_CONFIG):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_CONFIG))
		if parsed is Dictionary:
			var data: Dictionary = parsed
			_port = int(data.get("port", _PORT))
			var listed: Variant = data.get("districts", [])
			if listed is Array and not (listed as Array).is_empty():
				names.clear()
				for item in listed as Array:
					var the_district_name := String(item).strip_edges()
					if the_district_name != "":
						names.append(the_district_name)
	var next := 1
	for the_district_name in names:
		_districts.append(_blank(next, the_district_name))
		next += 1
	_here = int(_districts[0]["id"])
	_parent = _here


func _blank(id: int, the_district_name: String) -> Dictionary:
	return {
		"id": id,
		"name": the_district_name,
		"available": true,
		"avatar_count": 0,
		"new_avatar_count": 0,
	}


func _store(channel: String, state: Dictionary) -> void:
	var packed := _pack(state) as Dictionary
	var before: Dictionary = _states.get(channel, {})
	_states[channel] = packed
	if _role == "host" and channel.begins_with("toon:"):
		_ensure_toon_puppet(channel, packed)
	state_changed.emit(channel)
	if _role != "host":
		return
	if _street_cogs(channel):
		# Only the players on that street see those Cogs. Every street going to
		# every player is most of the traffic once the streets are full.
		var step := _street_step(channel, packed)
		for peer in _street_watch:
			if String(_street_watch[peer]) == channel and _peers.has(peer):
				_receive_state.rpc_id(int(peer), _STREET_STEP + channel, step)
		return
	if channel.begins_with("toon:"):
		_wire.share(channel, before, packed, multiplayer.get_peers(), _states, _tell_card)
		return
	_receive_state.rpc(channel, packed)


func _tell_card(peer: int, channel: String, card: Dictionary) -> void:
	_receive_state.rpc_id(peer, channel, card)


## The Cogs that turned a corner, landed or left since the last send. A player
## who steps onto the street gets the whole list first, then only these.
func _street_step(channel: String, packed: Dictionary) -> Dictionary:
	var before: Dictionary = _street_sent.get(channel, {})
	var the_now := {}
	var rows: Array = []
	for item in packed.get("rows", []):
		if not (item is Dictionary):
			continue
		var row: Dictionary = item
		var id := int(row.get("do_id", 0))
		var sig := "%s:%s:%s:%s:%s" % [row.get("phase", -1), row.get("pathed", false), row.get("slot", 0), row.get("edges", 0), row.get("take_stage", "")]
		the_now[id] = sig
		if String(before.get(id, "")) != sig:
			rows.append(row)
	var gone: Array = []
	for id in before:
		if not the_now.has(id):
			gone.append(id)
	_street_sent[channel] = the_now
	return {"rows": rows, "gone": gone}


func _apply_street_step(channel: String, step: Dictionary) -> void:
	var fresh := {}
	for item in step.get("rows", []):
		if item is Dictionary:
			fresh[int((item as Dictionary).get("do_id", 0))] = item
	var gone: Array = step.get("gone", [])
	var rows: Array = []
	for item in (_states.get(channel, {}) as Dictionary).get("rows", []):
		if not (item is Dictionary):
			continue
		var id := int((item as Dictionary).get("do_id", 0))
		if gone.has(id):
			continue
		if fresh.has(id):
			rows.append(fresh[id])
			fresh.erase(id)
		else:
			rows.append(item)
	rows.append_array(fresh.values())
	_states[channel] = {"rows": rows}
	state_changed.emit(channel)


## "suits:<district>:<street>". Factories, mints and offices have boards of
## their own and still go to everyone.
func _street_cogs(channel: String) -> bool:
	if not channel.begins_with("suits:"):
		return false
	var slug := channel.get_slice(":", 2)
	return load("res://scenes/streets/street_suits.gd").STREETS.has(slug)


func _where_text() -> String:
	if _welcome:
		return "You are currently in the \"Welcome Valley\" District, within \"%s\"." % _name_of(_parent)
	return "You are currently in the \"%s\" District." % _seat_name()


func _roster_text() -> String:
	var lines: PackedStringArray = []
	for row in _sorted():
		var marker := ""
		if int(row["id"]) == _seat_id():
			marker = "  (you are here)"
		lines.append("%s   %s%s" % [String(row["name"]), _pop_text(int(row["avatar_count"])), marker])
	return "\n".join(lines)


func _sorted() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var welcome_count := -1
	for row in _districts:
		if int(row.get("id", -1)) == WELCOME_VALLEY:
			welcome_count = int(row.get("avatar_count", 0))
			continue
		if bool(row.get("available", false)):
			rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a["name"]) < String(b["name"])
	)
	# The host counts Welcome Valley itself. Clients use the number it sent.
	if _role != "client" or welcome_count < 0:
		welcome_count = _welcome_pop()
	rows.append({
		"id": WELCOME_VALLEY,
		"name": "Welcome Valley",
		"available": true,
		"avatar_count": welcome_count,
		"new_avatar_count": 0,
	})
	return rows


func _welcome_pop() -> int:
	var total := 0
	if _welcome:
		total += 1
	for peer in _peers:
		if int(_peers[peer]) == WELCOME_VALLEY:
			total += 1
	return total


func _pop_text(count: int) -> String:
	if count <= LOW_POP:
		return "Quiet"
	if count <= MID_POP:
		return "Ideal"
	return "Full"


func _full(id: int) -> bool:
	if id == WELCOME_VALLEY:
		return false
	return _count_of(id) > MID_POP


func _count_of(id: int) -> int:
	for row in _districts:
		if int(row["id"]) == id:
			return int(row["avatar_count"])
	return 0


func _seat_id() -> int:
	if _welcome:
		return WELCOME_VALLEY
	return _here


func _seat_name() -> String:
	if _welcome:
		return "Welcome Valley"
	return _name_of(_here)


func _name_of(id: int) -> String:
	if id == WELCOME_VALLEY:
		return "Welcome Valley"
	for row in _districts:
		if int(row["id"]) == id:
			return String(row["name"])
	return "Sillyville"


func _join_named(the_district_name: String) -> String:
	var wanted := the_district_name.strip_edges()
	if wanted == "":
		return _where_text()
	if wanted.to_lower() == "welcome valley":
		return _join_id(WELCOME_VALLEY)
	for row in _districts:
		if String(row["name"]).to_lower() == wanted.to_lower():
			return _join_id(int(row["id"]))
	return "Unknown district \"%s\"." % wanted


func _join_id(id: int) -> String:
	if not _known(id):
		return "Unknown district."
	if _full(id) and id != _seat_id():
		return "Sorry, that district is full. Please try another one."
	if _role == "client":
		_request_join.rpc_id(1, id)
		return "Asking to enter the %s District." % _name_of(id)
	return _take_seat(0, id)


func _known(id: int) -> bool:
	if id == WELCOME_VALLEY:
		return true
	for row in _districts:
		if int(row["id"]) == id:
			return true
	return false


func _take_seat(peer: int, id: int) -> String:
	if _full(id) and not (peer == 0 and id == _seat_id()):
		return "Sorry, that district is full. Please try another one."
	var previous := -1
	if peer == 0:
		if id == WELCOME_VALLEY:
			if not _welcome:
				_parent = _here
			_welcome = true
		else:
			_welcome = false
			_here = id
			_parent = id
	else:
		previous = int(_peers.get(peer, -1))
		_peers[peer] = id
	_recount()
	_broadcast()
	districts_changed.emit()
	if _dedicated and peer != 0 and previous != id:
		_print_move(peer, previous, id)
	if peer == 0:
		return "You are in the %s District." % _seat_name()
	return ""


func _open_district(the_district_name: String) -> String:
	if not is_authority():
		return "Only the district AI can open a district."
	var clean := the_district_name.strip_edges()
	if clean == "":
		return "Name the district."
	for row in _districts:
		if String(row["name"]).to_lower() == clean.to_lower():
			return "%s is already open." % String(row["name"])
	var id := 1
	for row in _districts:
		id = maxi(id, int(row["id"]) + 1)
	_districts.append(_blank(id, clean))
	_recount()
	_broadcast()
	districts_changed.emit()
	return "Opened the %s District." % clean


func _host_game(port: int) -> String:
	if _role == "host":
		return "Already hosting on port %d." % _port
	if _role == "client":
		return "Leave the server with ~district close before hosting."
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, 128, 3)
	if err != OK:
		return "Could not host on port %d." % port
	_port = port
	multiplayer.multiplayer_peer = peer
	_role = "host"
	_HOLIDAYS.republish_county()
	_HOLIDAYS.republish()
	_publish_clock()
	_recount()
	if _dedicated:
		return "Hosting %d districts on UDP port %d." % [_districts.size(), port]
	return "Hosting %d districts on port %d. You are in %s." % [_districts.size(), port, _seat_name()]


func _join_server(address: String, port: int) -> String:
	if _role != "offline":
		return "Leave the current server with ~district close first."
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, port, 3)
	if err != OK:
		return "Could not join %s:%d." % [address, port]
	_last_address = address
	_last_port = port
	multiplayer.multiplayer_peer = peer
	_role = "client"
	_forget_clock()
	return "Joining %s:%d." % [address, port]


func _disconnect_net() -> String:
	if _role == "offline":
		return "You are already on the local district."
	if _role == "host":
		_close_district()
		return "Closing the district."
	_voluntary = true
	_finish_offline()
	return "Back on the local district, %s." % _seat_name()


func _close_district() -> void:
	_voluntary = true
	if not _reset_told and multiplayer.multiplayer_peer != null:
		_reset_told = true
		_boot.rpc(153)
		_drop_host_soon()
		return
	_finish_offline()


func _drop_host_soon() -> void:
	# The boot packet has to leave before this process drops the link.
	await get_tree().create_timer(0.5).timeout
	_finish_offline()


func _finish_offline() -> void:
	_forget_holidays(_role == "client")
	_role = "offline"
	_forget_clock()
	_peers.clear()
	multiplayer.multiplayer_peer = null
	_recount()
	districts_changed.emit()


## The shared list belongs to the game being left. A toon who was only visiting goes back
## to their own calendar.
func _forget_holidays(visiting: bool) -> void:
	_states.erase("holidays")
	if visiting:
		_HOLIDAYS.back_to_own_dates()


func _recount() -> void:
	if _role == "client":
		return
	for row in _districts:
		row["avatar_count"] = 0
		row["new_avatar_count"] = 0
	if not _dedicated:
		_add_pop(_seat_id())
	for peer in _peers:
		_add_pop(int(_peers[peer]))


func _add_pop(id: int) -> void:
	if id == WELCOME_VALLEY:
		return
	for row in _districts:
		if int(row["id"]) == id:
			row["avatar_count"] = int(row["avatar_count"]) + 1
			return


func _broadcast() -> void:
	if _role != "host":
		return
	_receive_districts.rpc(_pack_rows())


func _pack_rows() -> Array:
	var rows: Array = []
	for row in _districts:
		rows.append(_pack(row))
	rows.append(_pack({
		"id": WELCOME_VALLEY,
		"name": "Welcome Valley",
		"available": true,
		"avatar_count": _welcome_pop(),
		"new_avatar_count": 0,
	}))
	return rows


func _self_peer() -> int:
	if _role == "offline":
		return 0
	return multiplayer.get_unique_id()


func _reserve_trolley(game_id: int) -> void:
	if _role == "client":
		_set_trolley.rpc_id(1, game_id)
		return
	_keep_trolley(_self_peer(), game_id)


func _keep_trolley(peer: int, game_id: int) -> void:
	peer = _rider(peer)
	if game_id == 0 or not _TROLLEY.has(game_id):
		_trolley_for.erase(peer)
		return
	_trolley_for[peer] = game_id


func _ask_board(district: int, slug: String, block: int, toon_name: String, hp: int, max_hp: int) -> void:
	if is_authority():
		_open_board(district, slug, block, peer_id(), toon_name, hp, max_hp)
		return
	if _role == "client":
		_request_board.rpc_id(1, district, slug, block, toon_name, hp, max_hp)


func _ask_hop(district: int, slug: String, block: int) -> void:
	if is_authority():
		_open_hop(district, slug, block, peer_id())
		return
	if _role == "client":
		_request_hop.rpc_id(1, district, slug, block)


func _ask_next(district: int, slug: String, block: int) -> void:
	if is_authority():
		_open_next(district, slug, block, peer_id())
		return
	if _role == "client":
		_request_next.rpc_id(1, district, slug, block)


func _ask_floor_hop(district: int, slug: String, block: int) -> void:
	if is_authority():
		_open_floor_hop(district, slug, block, peer_id())
		return
	if _role == "client":
		_request_floor_hop.rpc_id(1, district, slug, block)


func _open_board(district: int, slug: String, block: int, peer: int, toon_name: String, hp: int, max_hp: int) -> void:
	var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
	if runs != null and runs.has_method("board"):
		runs.call("board", district, slug, block, peer, toon_name, hp, max_hp)


func _open_hop(district: int, slug: String, block: int, peer: int) -> void:
	var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
	if runs != null and runs.has_method("hop"):
		runs.call("hop", district, slug, block, peer)


func _open_next(district: int, slug: String, block: int, peer: int) -> void:
	var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
	if runs != null and runs.has_method("next_floor"):
		runs.call("next_floor", district, slug, block, peer)


func _cogdo_act(peer: int, district: int, slug: String, run_id: int, op: String, suit: int, x: float, y: float, h: float) -> void:
	var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
	if runs != null and runs.has_method("cogdo_act"):
		runs.call("cogdo_act", district, slug, run_id, peer, op, suit, x, y, h)


func _open_floor_hop(district: int, slug: String, block: int, peer: int) -> void:
	var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
	if runs != null and runs.has_method("floor_hop"):
		runs.call("floor_hop", district, slug, block, peer)


func _ask_fight(district: int, slug: String, cog_id: int, toon_name: String, hp: int, max_hp: int) -> void:
	if is_authority():
		_open_fight(district, slug, cog_id, peer_id(), toon_name, hp, max_hp)
		return
	if _role == "client":
		_request_fight.rpc_id(1, district, slug, cog_id, toon_name, hp, max_hp)


func _ask_factory(district: int, cog_id: int, where: Vector3, yaw: float, toon_name: String, hp: int, max_hp: int) -> void:
	if is_authority():
		_open_factory(district, cog_id, where, yaw, peer_id(), toon_name, hp, max_hp)
		return
	if _role == "client":
		_request_factory.rpc_id(1, district, cog_id, where.x, where.y, where.z, yaw, toon_name, hp, max_hp)


func _ask_factory_switch(trip: int, kind: int, ent_id: int, on: bool) -> void:
	if _role == "client":
		_request_factory_switch.rpc_id(1, trip, kind, ent_id, on)
		return
	_keep_factory_switch(peer_id(), trip, kind, ent_id, on)
	_factory_switch.rpc(trip, kind, ent_id, on)


func _keep_factory_switch(peer: int, trip: int, kind: int, ent_id: int, on: bool) -> void:
	var board := get_node_or_null("/root/StreetTraffic/FactoryBoard")
	if board == null or not board.has_method("act"):
		return
	board.call("act", peer, "switch", {"trip": trip, "kind": kind, "id": ent_id, "on": on})


func _apply_factory_switch(trip: int, kind: int, ent_id: int, on: bool) -> void:
	var elevator := load("res://scenes/cog_hq/factory_elevator.gd") as GDScript
	var here := 0
	if elevator != null:
		here = int(elevator.trip_id)
	if trip > 0 and here > 0 and trip != here:
		return
	var doors := get_tree().root.find_child("FactoryDoors", true, false)
	if doors != null and doors.has_method("apply_switch"):
		doors.call("apply_switch", kind, ent_id, on)


func _boarding_act(sender: int, action: String, payload: Dictionary) -> void:
	var party := get_node_or_null("/root/StreetTraffic/BoardingParty")
	if party != null and party.has_method("act_from"):
		party.call("act_from", sender, action, payload)


func _facility_act(sender: int, action: String, payload: Dictionary) -> void:
	if action.begins_with("task_"):
		_task_act(sender, action, payload)
		return
	# The treasures in the playgrounds come in this way too, for the same reason.
	if action.begins_with("treasure_"):
		var treasures := get_node_or_null("TreasureBoard")
		if treasures == null:
			treasures = (load("res://scenes/playgrounds/treasure_board.gd") as GDScript).new()
			treasures.name = "TreasureBoard"
			add_child(treasures)
		treasures.call("act", sender, int(_peers.get(sender, district_id())), action, payload)
		return
	var trips := get_node_or_null("/root/StreetTraffic/FacilityTrips")
	if trips != null:
		trips.call("act", sender, int(_peers.get(sender, district_id())), action, payload)


## Battles for a ToonTask. They come in on the facility call, so no old game needs a new one.
func _task_act(sender: int, action: String, payload: Dictionary) -> void:
	if action == "task_building":
		var traffic := get_node_or_null("/root/StreetTraffic")
		if traffic != null:
			var depts := ""
			for letter: String in ["c", "l", "m", "s", "p"]:
				if String(payload.get("depts", "")).contains(letter):
					depts += letter
			traffic.call("task_building", int(_peers.get(sender, district_id())), String(payload.get("slug", "")), depts, clampi(int(payload.get("floors", 1)), 1, 5), clampi(int(payload.get("departments", 1)), 1, 5), bool(payload.get("here", false)))
		return
	if action == "task_boss":
		var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
		if runs != null:
			runs.call("note_visitor", sender, payload)
		return
	if action == "task_harder":
		var runs := get_node_or_null("/root/StreetTraffic/BuildingRuns")
		if runs != null:
			runs.call("ask_harder", sender)
		return
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights == null:
		return
	match action:
		"task_unite":
			fights.call("note_unite", sender)
		"task_fight":
			fights.call("open_task", int(_peers.get(sender, district_id())), String(payload.get("slug", "")), sender, payload)
		"task_second":
			fights.call("send_second", sender, int(payload.get("fight", 0)), bool(payload.get("mixed", false)), String(payload.get("want", "")).left(1))


func _factory_act(sender: int, action: String, payload: Dictionary) -> void:
	var board := get_node_or_null("/root/StreetTraffic/FactoryBoard")
	if board == null or not board.has_method("act"):
		return
	var district := int(payload.get("district", 1))
	if _peers.has(sender):
		district = int(_peers[sender])
	payload["district"] = district
	board.call("act", sender, action, payload)


func _open_factory(district: int, cog_id: int, where: Vector3, yaw: float, peer: int, toon_name: String, hp: int, max_hp: int) -> void:
	var board := get_node_or_null("/root/StreetTraffic/FactoryBoard")
	if board != null and board.has_method("engage"):
		board.call("engage", district, cog_id, where, yaw, peer, toon_name, hp, max_hp)


func _ask_gag(fight_id: int, track: int, level: int, target: int, the_exp: int, locked := true) -> void:
	if is_authority():
		_choose_fight(fight_id, peer_id(), track, level, target, the_exp, locked)
		return
	if _role == "client":
		_choose_gag.rpc_id(1, fight_id, track, level, target, the_exp, locked)


## The boss room that player is in. boss_room.gd runs it.
func _boss_act(sender: int, method: String, args: Array = []) -> Variant:
	var trips := get_node_or_null("/root/StreetTraffic/FacilityTrips")
	var room: RefCounted = trips.call("room_of", sender) if trips != null else null
	return room.callv(method, args) if room != null else null


func _accept_vp_hit(sender: int, kind: String) -> void:
	var dealt: Variant = _boss_act(sender, "vp_hit", [sender, kind])
	if dealt != null and int(dealt) > 0 and sender > 0:
		_grant_hurt(sender, int(dealt))


func _accept_vp_throw(sender: int, x: float, y: float, z: float, fx: float, fy: float, fz: float, ux: float, uy: float, uz: float, power: float) -> void:
	_boss_act(sender, "vp_throw", [sender, [x, y, z, fx, fy, fz, ux, uy, uz, power]])


func _vp_report(kind: String) -> void:
	if is_authority():
		_accept_vp_hit(peer_id(), kind)
		return
	if _role == "client":
		_request_vp_hit.rpc_id(1, kind)


func _vp_throw(x: float, y: float, z: float, fx: float, fy: float, fz: float, ux: float, uy: float, uz: float, power: float) -> void:
	if is_authority():
		_accept_vp_throw(peer_id(), x, y, z, fx, fy, fz, ux, uy, uz, power)
		return
	if _role == "client":
		_request_vp_throw.rpc_id(1, x, y, z, fx, fy, fz, ux, uy, uz, power)


func _grant_hurt(target: int, amount: int) -> void:
	if target <= 0 or amount <= 0 or not _avatars.has(target):
		return
	var left := _BANK.last_laugh(int(_avatars[target]), amount)
	var shifted: Dictionary = _BANK.shift(int(_avatars[target]), -left)
	if shifted.is_empty():
		return
	# Below zero when Last Laugh stopped the hit. An older game only ever uses it as a least.
	var maximum := int(shifted["max_hp"]) * (-1 if left != amount else 1)
	var seq := int(shifted["seq"])
	var gained := int(shifted["gained"])
	if target == ToonNet.peer_id():
		_take_heal(maximum, seq, gained)
		return
	_apply_heal.rpc_id(target, maximum, seq, gained)


func _grant_cj_heal(target: int, amount: int) -> void:
	if target <= 0 or amount <= 0 or not _avatars.has(target):
		return
	var healed: Dictionary = _BANK.heal(int(_avatars[target]), amount)
	if healed.is_empty():
		return
	var maximum := int(healed["max_hp"])
	var seq := int(healed["seq"])
	var gained := int(healed["gained"])
	if target == ToonNet.peer_id():
		_take_heal(maximum, seq, gained)
		return
	_apply_heal.rpc_id(target, maximum, seq, gained)


func _heal_toon(target: int) -> void:
	if target <= 0:
		return
	if is_authority():
		_grant_heal(target)
		return
	if _role == "client":
		_request_heal.rpc_id(1, target)


func _grant_heal(target: int) -> void:
	if target <= 0 or not _avatars.has(target):
		return
	var amount := 1
	var sim := load("res://scenes/cog_hq/vp_district.gd") as GDScript
	if sim != null:
		amount = int(sim.call("pie_toonup"))
	var healed: Dictionary = _BANK.heal(int(_avatars[target]), amount)
	if healed.is_empty():
		return
	var maximum := int(healed["max_hp"])
	var seq := int(healed["seq"])
	var gained := int(healed["gained"])
	if target == ToonNet.peer_id():
		_take_heal(maximum, seq, gained)
		return
	_apply_heal.rpc_id(target, maximum, seq, gained)


func _take_heal(max_hp: int, seq: int, gained: int) -> void:
	if seq <= _BANK.laff_seq() or gained == 0:
		return
	_BANK.note_laff_seq(seq)
	var loadout := ToonLoadout.in_play()
	var maximum := maxi(max_hp, loadout.max_hp)
	if gained > 0:
		loadout.set_hp(loadout.hp, maximum)
		loadout.gain_hp(gained)
	else:
		loadout.set_hp(loadout.hp + gained, maximum)
		if max_hp < 0:
			preload("res://scenes/know_how/know_how.gd").note_laugh(true)
	loadout.save()


func _set_battle_laff(hp: int, max_hp: int) -> void:
	if is_authority():
		_apply_battle_laff(peer_id(), hp, max_hp)
		return
	if _role == "client":
		_request_laff.rpc_id(1, hp, max_hp)


## Laff from outside the battle's own moves, such as a Unite. In a battle it goes on top of the
## count the battle keeps. Anywhere else the Toon's own numbers are stored.
static func gain_laff(amount: int, hp: int, max_hp: int) -> void:
	var net := live()
	if net == null:
		return
	if is_authority():
		net._apply_gain(net.peer_id(), amount, hp, max_hp)
	elif net._role == "client":
		net._request_gain.rpc_id(1, amount, hp, max_hp)


func _apply_gain(peer: int, amount: int, hp: int, max_hp: int) -> void:
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights == null or not bool(fights.call("gain_laff", peer, amount, max_hp)):
		persist_laff(avatar_of(peer), hp, max_hp)


func _apply_battle_laff(peer: int, hp: int, max_hp: int) -> void:
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights != null and fights.has_method("set_laff"):
		fights.call("set_laff", peer, hp, max_hp)
	# A turn-in happens outside a fight. The district row is what the next
	# battle reads, so the full laff has to be stored even with no fight open.
	persist_laff(avatar_of(peer), hp, max_hp)


func _finish_reward(fight_id: int) -> void:
	if is_authority():
		_close_reward(fight_id, peer_id())
		return
	if _role == "client":
		_reward_done.rpc_id(1, fight_id)


func _open_fight(district: int, slug: String, cog_id: int, peer: int, toon_name: String, hp: int, max_hp: int) -> void:
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights != null and fights.has_method("open_fight"):
		fights.call("open_fight", district, slug, cog_id, peer, toon_name, hp, max_hp)


func _choose_fight(fight_id: int, peer: int, track: int, level: int, target: int, the_exp: int, locked := true) -> void:
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights != null and fights.has_method("choose"):
		fights.call("choose", fight_id, peer, track, level, target, the_exp, locked)


func _ask_building(district: int, slug: String, mode: String, plan: Dictionary) -> void:
	if is_authority():
		var traffic := get_node_or_null("/root/StreetTraffic")
		if traffic == null:
			return
		var block := int(plan.get("block", 0))
		if mode == "free":
			var runs := traffic.get_node_or_null("BuildingRuns")
			if runs != null and runs.has_method("occupied") and bool(runs.call("occupied", district, slug, block)):
				return
			if traffic.has_method("retake_building"):
				traffic.call("retake_building", district, slug, block)
			return
		var clean: Dictionary = traffic.call("clean_plan", slug, plan, mode == "take")
		if not clean.is_empty():
			traffic.call("start_takeover", district, slug, clean)
		return
	if _role == "client":
		_request_building.rpc_id(1, district, slug, mode, plan)


func _ask_summon(district: int, slug: String, query: String, level: int, near: Vector3) -> void:
	if is_authority():
		var traffic := get_node_or_null("/root/StreetTraffic")
		if traffic != null and traffic.has_method("summon"):
			traffic.call("summon", district, slug, query, level, near)
		return
	if _role == "client":
		_request_summon.rpc_id(1, district, slug, query, level, near.x, near.y, near.z)


func _trolley_seat_channel(district: int, place: String) -> String:
	return "trolley-seats:%d:%s" % [district, place]


func _seat_row(state: Dictionary) -> Array:
	var row := [0, 0, 0, 0]
	var raw: Variant = state.get("seats", [])
	if raw is Array:
		var seats: Array = raw
		for i in range(mini(4, seats.size())):
			row[i] = int(seats[i])
	return row


func _claim_trolley_seat(place: String, peer: int = -1, district: int = -1) -> int:
	if not is_authority():
		if _role == "client":
			_request_trolley_seat.rpc_id(1, place, district_id())
		return -1
	if peer < 0:
		peer = _self_peer()
	if district < 0:
		district = district_id()
	var channel := _trolley_seat_channel(district, place)
	var row := _seat_row(latest(channel))
	var clock := _trolley_clock_channel(district, place)
	var until := int(latest(clock).get("until", 0))
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	if until > 0 and now_ms >= until + TROLLEY_LEAVES_MS + TROLLEY_RETURNS_MS:
		# The car that came back is empty, even while its last riders are still reading the rules.
		row = [0, 0, 0, 0]
		publish(clock, {"until": 0})
	elif until > 0 and now_ms >= until:
		return -1
	for i in range(4):
		if int(row[i]) == peer:
			return i
	for i in range(4):
		if int(row[i]) == 0:
			row[i] = peer
			publish(channel, {"seats": row})
			# TOON_BOARD_TIME. The trolley waits a second for a toon who jumps on at the last moment.
			if until > now_ms and until < now_ms + 1000:
				publish(clock, {"until": now_ms + 1000})
			return i
	return -1


func _release_trolley_seat(place: String, peer: int = -1, district: int = -1) -> void:
	if not is_authority():
		if _role == "client":
			_release_trolley_seat_rpc.rpc_id(1, place, district_id())
		return
	if peer < 0:
		peer = _self_peer()
	if district < 0:
		district = district_id()
	var channel := _trolley_seat_channel(district, place)
	var row := _seat_row(latest(channel))
	var changed := false
	for i in range(4):
		if int(row[i]) == peer:
			row[i] = 0
			changed = true
	if changed:
		publish(channel, {"seats": row})
		var occupied := false
		for i in range(4):
			if int(row[i]) != 0:
				occupied = true
		if not occupied:
			_clear_trolley_clock(place, district)


func _trolley_clock_channel(district: int, place: String) -> String:
	return "trolley-clock:%d:%s" % [district, place]


func _join_trolley_clock(place: String, district: int = -1) -> void:
	if not is_authority():
		if _role == "client":
			_request_trolley_clock.rpc_id(1, place, district_id())
		return
	if district < 0:
		district = district_id()
	var channel := _trolley_clock_channel(district, place)
	var the_now := int(Time.get_unix_time_from_system() * 1000.0)
	var until := int(latest(channel).get("until", 0))
	if until > 0:
		return
	publish(channel, {"until": the_now + _TROLLEY_COUNT_MS})


func _clear_trolley_clock(place: String, district: int = -1) -> void:
	if not is_authority():
		if _role == "client":
			_clear_trolley_clock_rpc.rpc_id(1, place, district_id())
		return
	if district < 0:
		district = district_id()
	publish(_trolley_clock_channel(district, place), {"until": 0})


func _trolley_clock(place: String) -> int:
	return int(latest(_trolley_clock_channel(district_id(), place)).get("until", 0))


func _trolley_seat(place: String, peer: int) -> int:
	var row := _seat_row(latest(_trolley_seat_channel(district_id(), place)))
	for i in range(4):
		if int(row[i]) == peer:
			return i
	return -1


func _trolley_seat_owner(place: String, index: int) -> int:
	if index < 0 or index > 3:
		return 0
	var row := _seat_row(latest(_trolley_seat_channel(district_id(), place)))
	return int(row[index])


func _picnic(peer: int, table: int, action: String, payload: Dictionary) -> void:
	if not is_authority() or table < 0 or table > 2 or peer <= 0:
		return
	var district := district_id()
	if peer != _self_peer() and _peers.has(peer):
		district = int(_peers[peer])
	var channel := "picnic:%d:%d" % [district, table]
	var the_now := int(Time.get_unix_time_from_system() * 1000.0)
	var next: Dictionary = _PICNIC.act(latest(channel), peer, action, payload, the_now)
	if next.is_empty():
		return
	_store(channel, next)


func _tick_picnic() -> void:
	if not is_authority():
		return
	var the_now := int(Time.get_unix_time_from_system() * 1000.0)
	var the_channels: Array[String] = []
	for key in _states.keys():
		var channel := String(key)
		if channel.begins_with("picnic:"):
			the_channels.append(channel)
	for channel in the_channels:
		var state: Dictionary = _states.get(channel, {})
		var next: Dictionary = _PICNIC.tick(state, the_now)
		if not next.is_empty():
			_store(channel, next)


func _clear_picnic_peer(peer: int) -> void:
	if not is_authority():
		return
	var the_now := int(Time.get_unix_time_from_system() * 1000.0)
	var the_channels: Array[String] = []
	for key in _states.keys():
		var channel := String(key)
		if channel.begins_with("picnic:"):
			the_channels.append(channel)
	for channel in the_channels:
		var state: Dictionary = _states.get(channel, {})
		var next: Dictionary = _PICNIC.act(state, peer, "leave", {}, the_now)
		if not next.is_empty():
			_store(channel, next)


func _clear_trolley_peer(peer: int) -> void:
	if not is_authority():
		return
	for key in _states.keys():
		var channel := String(key)
		if not channel.begins_with("trolley-seats:"):
			continue
		var row := _seat_row(_states[channel])
		var changed := false
		for i in range(4):
			if int(row[i]) == peer:
				row[i] = 0
				changed = true
		if changed:
			publish(channel, {"seats": row})
			if row == [0, 0, 0, 0]:
				publish(channel.replace("trolley-seats", "trolley-clock"), {"until": 0})


func _begin_trolley(avoid: int, peer: int = -1, district: int = -1, group: int = 1, party: Array = []) -> int:
	if district < 0:
		district = district_id()
	if peer < 0:
		peer = _self_peer()
	var have := latest(_ride_of(peer))
	if bool(have.get("open", false)) and int(have.get("id", 0)) != 0 and not (have.get("results", {}) as Dictionary).has(str(_rider(peer))):
		return int(have["id"])
	if not is_authority():
		if _role == "client":
			_request_trolley.rpc_id(1, avoid, district_id(), clampi(group, 1, 4), party)
		return 0
	# The pool follows who is actually seated, not a client that counted only itself.
	var clean: Array[int] = []
	for id: int in _ids(party):
		if id > 0 and not clean.has(id) and clean.size() < 4:
			clean.append(id)
	if not clean.has(_rider(peer)) and clean.size() < 4:
		clean.append(_rider(peer))
	for rider in clean:
		_leave_trolley(rider)
	_rides_dealt += 1
	var first := 0 if clean.size() > 1 and _HOLIDAYS.event_on("tracks") else -1
	return _deal_trolley("trolley:%d:%d" % [district, _rides_dealt], clean, avoid, first)


## Offline play files the toon as peer 1 on the trolley, and this process as 0.
func _rider(peer: int) -> int:
	return peer if peer > 0 else peer_id()


## Each group that boards together has its own game, so two groups never share one.
func _ride_of(peer: int) -> String:
	var found := ""
	var newest := -1
	for key: Variant in _states:
		var channel := String(key)
		if not channel.begins_with("trolley:"):
			continue
		var row: Dictionary = _states[key]
		if int(row.get("stamp", 0)) > newest and trolley_left(row).has(_rider(peer)):
			newest = int(row.get("stamp", 0))
			found = channel
	return found


func _deal_trolley(channel: String, party: Array[int], avoid: int, track_round: int, votes: Dictionary = {}, follow: int = 0) -> int:
	# A rider asked for this game with ~mg. That comes before the draw.
	var picked := 0
	for rider in party:
		var asked := int(_trolley_for.get(rider, 0))
		_trolley_for.erase(rider)
		if picked == 0 and _TROLLEY.has(asked):
			picked = asked
	if picked == _TRACKS and track_round < 0 and party.size() > 1:
		track_round = 0
	if picked == 0 and track_round >= 0:
		picked = _TRACKS if track_round % 2 == 0 else follow
	if picked == 0:
		var pool := _trolley_pool(party.size())
		if pool.size() > 1:
			pool.erase(avoid)
		picked = pool[randi() % pool.size()]
	var purse := {}
	for rider in party:
		purse[str(rider)] = int(votes.get(str(rider), TRACK_VOTES))
	var now_ms := int(Time.get_unix_time_from_system() * 1000.0)
	publish(channel, {
		"id": picked,
		"open": true,
		"score": 0,
		"by": party[0],
		"stamp": now_ms,
		"seed": randi(),
		"players": party.size(),
		"rules_until": now_ms + 16000,
		"skips": [],
		"ready": [],
		"skipped": false,
		"party": party,
		"gone": [],
		"again": [],
		"track_round": track_round,
		"votes": purse,
	})
	return picked


func _again_trolley(peer: int = -1) -> void:
	if not is_authority():
		if _role == "client":
			_request_trolley_again.rpc_id(1)
		return
	if peer < 0:
		peer = _self_peer()
	var channel := _ride_of(peer)
	var row := latest(channel).duplicate(true)
	# Already dealt into the next game, or not on a trolley at all.
	if row.is_empty() or not (row.get("results", {}) as Dictionary).has(str(_rider(peer))):
		return
	var again := _ids(row.get("again", []))
	if not again.has(_rider(peer)):
		again.append(_rider(peer))
	row["again"] = again
	publish(channel, row)
	_deal_again(channel)


## Everyone who stayed has pressed Play Again. Toons who went home are not dealt in.
func _deal_again(channel: String) -> void:
	var row := latest(channel)
	var again := _ids(row.get("again", []))
	var left := trolley_left(row)
	if again.is_empty() or left.is_empty():
		return
	for rider in left:
		if not again.has(rider):
			return
	var track_round := int(row.get("track_round", -1))
	var votes: Dictionary = row.get("votes", {})
	if track_round >= 0:
		if bool(row.get("skipped", false)):
			# They skipped out to the gag shop, so this is a new ride.
			track_round = 0 if left.size() > 1 else -1
			votes = {}
		elif left.size() < 2:
			track_round = -1
		elif track_round < LAST_TRACK_ROUND:
			track_round += 1
		else:
			track_round = 0
			votes = {}
	_deal_trolley(channel, left, int(row.get("id", 0)), track_round, votes, int(row.get("next", 0)))


func _leave_trolley(peer: int = -1) -> void:
	if not is_authority():
		if _role == "client":
			_request_trolley_leave.rpc_id(1)
		return
	if peer < 0:
		peer = _self_peer()
	var channel := _ride_of(peer)
	if channel == "":
		return
	var row := latest(channel).duplicate(true)
	var gone := _ids(row.get("gone", []))
	gone.append(_rider(peer))
	row["gone"] = gone
	if trolley_left(row).is_empty():
		for side: String in [channel, _side_of(channel, "mgplay"), _side_of(channel, "maze")]:
			forget(side)
		return
	row["open"] = _still_playing(row)
	var skips := _ids(row.get("skips", [])).filter(func(rider: int) -> bool: return not gone.has(rider))
	row["skips"] = skips
	# The toons who stayed may be enough for the skip now.
	if int(row.get("rules_until", 0)) > int(Time.get_unix_time_from_system() * 1000.0) and skips.size() >= int(trolley_left(row).size() / 2.0) + 1:
		row["skipped"] = true
	# Nobody waits at the rules, or for a race pick, on a toon who has gone.
	if _all_ready(row):
		row["rules_until"] = mini(int(row.get("rules_until", 0)), int(Time.get_unix_time_from_system() * 1000.0))
	publish(channel, row)
	_deal_again(channel)


func _all_ready(row: Dictionary) -> bool:
	var ready := _ids(row.get("ready", []))
	for rider in trolley_left(row):
		if not ready.has(rider):
			return false
	return true


func _still_playing(row: Dictionary) -> bool:
	for rider in trolley_left(row):
		if not (row.get("results", {}) as Dictionary).has(str(rider)):
			return true
	return false


## What one group shares inside its game sits beside its own row.
func _side_of(channel: String, side: String) -> String:
	return side + channel.trim_prefix("trolley")


func _trolley_pool(group: int) -> Array[int]:
	if group <= 1:
		return _TROLLEY_ONE.duplicate()
	if group == 2:
		return _TROLLEY_TWO.duplicate()
	return _TROLLEY_MANY.duplicate()


func _vote_trolley_skip(peer: int = -1) -> bool:
	if not is_authority():
		if _role == "client":
			_request_trolley_skip.rpc_id(1, district_id())
		return false
	if peer < 0:
		peer = _self_peer()
	var channel := _ride_of(peer)
	var have := latest(channel)
	if not bool(have.get("open", false)):
		return false
	if bool(have.get("skipped", false)):
		return true
	var skips: Array = []
	var raw: Variant = have.get("skips", [])
	if raw is Array:
		skips = (raw as Array).duplicate()
	var listed := false
	for item in skips:
		if int(item) == peer:
			listed = true
	if not listed:
		skips.append(peer)
	var group := maxi(trolley_left(have).size(), 1)
	var skipped := skips.size() >= int(group / 2) + 1
	have["skips"] = skips
	have["skipped"] = skipped
	publish(channel, have)
	return skipped


func _vote_trolley_ready(peer: int = -1) -> void:
	if not is_authority():
		if _role == "client":
			_request_trolley_ready.rpc_id(1, district_id())
		return
	if peer < 0:
		peer = _self_peer()
	var channel := _ride_of(peer)
	var have := latest(channel)
	if not bool(have.get("open", false)) or bool(have.get("skipped", false)):
		return
	var the_ready: Array = []
	var raw: Variant = have.get("ready", [])
	if raw is Array:
		the_ready = (raw as Array).duplicate()
	if _ids(the_ready).has(_rider(peer)):
		return
	the_ready.append(_rider(peer))
	have["ready"] = the_ready
	if _all_ready(have):
		have["rules_until"] = int(Time.get_unix_time_from_system() * 1000.0)
	publish(channel, have)


func _finish_trolley(score: int, pouch: int = 0, limit: int = 0, peer: int = -1) -> void:
	if not is_authority():
		if _role == "client":
			_submit_trolley.rpc_id(1, score, pouch, limit, district_id())
		return
	if peer < 0:
		peer = _self_peer()
	var channel := _ride_of(peer)
	if channel == "":
		return
	var have := latest(channel).duplicate(true)
	var results: Dictionary = have.get("results", {})
	var who := str(_rider(peer))
	var track_round := int(have.get("track_round", -1))
	# Doing well in the games between buys more votes for the next Trolley Tracks.
	if not results.has(who) and track_round >= 0 and track_round < LAST_TRACK_ROUND and int(have.get("id", 0)) != _TRACKS:
		var votes: Dictionary = have.get("votes", {})
		votes[who] = int(votes.get(who, 0)) + clampi(score, 0, 255)
		have["votes"] = votes
	results[who] = {"beans": score, "pouch": pouch, "limit": limit}
	have["results"] = results
	have["score"] = score
	# The first score used to close the round. Everyone else then dealt a new game.
	have["open"] = _still_playing(have)
	publish(channel, have)


static func silence_keep(silent: bool) -> void:
	var net := live()
	if net != null:
		net._silence_keep = silent


static func keep_toon() -> void:
	var net := live()
	if net == null or net._silence_keep:
		return
	var av_id := ToonRoster.avatar_id()
	if av_id <= 0:
		return
	var record: Dictionary = _BANK.merge_exp(av_id, _BANK.capture())
	if ToonNet.is_authority():
		_BANK.store(av_id, record)
		_BOOSTS.hear(av_id, record.get("boosts"))
		net._avatars[ToonNet.peer_id()] = av_id
		return
	if net._role == "client":
		net._keep_toon.rpc_id(1, record)


static func claim_toon() -> void:
	var net := live()
	if net == null:
		return
	var av_id := ToonRoster.avatar_id()
	if av_id <= 0:
		return
	var record: Dictionary = _BANK.capture()
	if ToonNet.is_authority():
		net._accept_claim(ToonNet.peer_id(), av_id, record)
		return
	if net._role == "client":
		net._claims_sent.append(record.duplicate(true))
		if net._claims_sent.size() > 4:
			net._claims_sent.pop_front()
		net._claim_toon.rpc_id(1, av_id, record)


static func avatar_of(peer: int) -> int:
	var net := live()
	if net == null:
		return 0
	return int(net._avatars.get(peer, 0))


static func stored_laff(peer: int) -> Vector2i:
	var row: Dictionary = _BANK.recall(avatar_of(peer))
	if row.is_empty():
		return Vector2i(-1, -1)
	return Vector2i(int(row.get("hp", 1)), int(row.get("max_hp", 1)))


static func stored_organic(peer: int, track: int) -> int:
	var row: Dictionary = _BANK.recall(avatar_of(peer))
	if row.is_empty():
		return -1
	var grown: Array = row.get("organic", [])
	if track < 0 or track >= grown.size():
		return -1
	return int(grown[track])


## The Know-How skills that Toon can use in a battle.
static func stored_skills(peer: int) -> Array:
	return _BANK.skills(avatar_of(peer))


static func spend_skill(peer: int, id: String) -> void:
	if live() != null and ToonNet.is_authority():
		_BANK.spend_skill(avatar_of(peer), id)


static func stored_exp(peer: int, track: int) -> int:
	var row: Dictionary = _BANK.recall(avatar_of(peer))
	if row.is_empty():
		return -1
	var experience: Array = row.get("exp", [])
	if track < 0 or track >= experience.size():
		return 0
	return int(experience[track])


## How many of each gag that Toon has left, by track and then level.
static func stored_counts(av_id: int) -> Array:
	var kept: Variant = _BANK.recall(av_id).get("counts", [])
	return kept as Array if kept is Array else []


static func persist_zero_gags(av_id: int, again := false) -> void:
	var net := live()
	if net == null or not ToonNet.is_authority():
		return
	_BANK.zero_gags(av_id, again)


static func set_battle_laff(hp: int, max_hp: int) -> void:
	var net := live()
	if net == null:
		return
	net._set_battle_laff(hp, max_hp)


## A pie in the VP hits another Toon. The district adds PieToonup and stores it.
static func heal_toon(peer: int) -> void:
	var net := live()
	if net == null or peer <= 0:
		return
	net._heal_toon(peer)


static func vp_begin() -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "vp_begin")
	elif net._role == "client":
		net._request_vp_begin.rpc_id(1)


static func vp_hit(kind: String) -> void:
	var net := live()
	if net == null or kind == "":
		return
	net._vp_report(kind)


static func vp_throw(at: Vector3, forward: Vector3, up: Vector3, power: float) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	net._vp_throw(at.x, at.y, at.z, forward.x, forward.y, forward.z, up.x, up.y, up.z, power)


static func cfo_begin() -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "cfo_begin")
	elif net._role == "client":
		net._request_cfo_begin.rpc_id(1)


static func cj_begin(hp: int, maximum: int) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "cj_begin", [hp, maximum])
	elif net._role == "client":
		net._request_cj_begin.rpc_id(1, hp, maximum)


static func ceo_begin(tables: int, flat_for: int) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "ceo_begin", [tables, flat_for])
	elif net._role == "client":
		net._request_ceo_begin.rpc_id(1, tables, flat_for)


static func ceo_driving() -> bool:
	return bool((load("res://scenes/cog_hq/facility_trips.gd") as GDScript).call("leading_boss"))


static func ceo_field(state: Dictionary) -> void:
	var net := live()
	if net == null or not ToonNet.networked() or not ceo_driving():
		return
	if is_authority():
		net._boss_act(peer_id(), "ceo_field", [peer_id(), state])
		return
	if net._role == "client":
		net._request_ceo_field.rpc_id(1, state)


static func ceo_serve(index: int) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "ceo_serve", [index])
		return
	if net._role == "client":
		net._request_ceo_serve.rpc_id(1, index)


static func ceo_seat(state: Dictionary) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "ceo_seat", [peer_id(), state])
		return
	if net._role == "client":
		net._request_ceo_seat.rpc_id(1, state)


static func ceo_hit(serial: int, kind: String, amount: int) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "ceo_hit", [serial, kind, amount])
		return
	if net._role == "client":
		net._request_ceo_hit.rpc_id(1, serial, kind, amount)


static func cj_hit(serial: int, kind: String, amount: int) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "cj_hit", [serial, kind, amount])
		return
	if net._role == "client":
		net._request_cj_hit.rpc_id(1, serial, kind, amount)


static func cj_field(state: Dictionary) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "cj_field", [peer_id(), state])
		return
	if net._role == "client":
		net._request_cj_field.rpc_id(1, state)


static func cj_shots(state: Dictionary) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "cj_shots", [peer_id(), state])
		return
	if net._role == "client":
		net._request_cj_shots.rpc_id(1, state)


static func cj_toonup(target: int, amount: int) -> void:
	var net := live()
	if net == null or not ToonNet.networked() or target <= 0 or amount <= 0:
		return
	if is_authority():
		net._grant_cj_heal(target, amount)
		return
	if net._role == "client":
		net._request_cj_toonup.rpc_id(1, target, amount)


static func cfo_field(state: Dictionary) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "cfo_field", [peer_id(), state])
		return
	if net._role == "client":
		net._request_cfo_field.rpc_id(1, state)


static func cfo_crane(state: Dictionary) -> void:
	var net := live()
	if net == null or not ToonNet.networked():
		return
	if is_authority():
		net._boss_act(peer_id(), "cfo_crane", [peer_id(), state])
		return
	if net._role == "client":
		net._request_cfo_crane.rpc_id(1, state)


static func cfo_hit(serial: int, kind: String, impact: float, scale: float) -> void:
	var net := live()
	if net == null or not ToonNet.networked() or kind == "":
		return
	if is_authority():
		net._boss_act(peer_id(), "cfo_hit", [serial, kind, impact, scale])
		return
	if net._role == "client":
		net._request_cfo_hit.rpc_id(1, serial, kind, impact, scale)


static func persist_laff(av_id: int, hp: int, max_hp: int) -> void:
	var net := live()
	if net == null or not ToonNet.is_authority():
		return
	_BANK.set_laff(av_id, hp, max_hp)


static func persist_gag(av_id: int, track: int, level: int) -> void:
	var net := live()
	if net == null or not ToonNet.is_authority():
		return
	_BANK.spend_gag(av_id, track, level)


## Gags that come back in the middle of a battle, as [track, level, how many].
static func persist_gifts(av_id: int, gifts: Array) -> void:
	var net := live()
	if net == null or not ToonNet.is_authority():
		return
	_BANK.give_gags(av_id, gifts)


static func persist_exp(av_id: int, amounts: Array, force: bool = false) -> void:
	var net := live()
	if net == null or not ToonNet.is_authority():
		return
	_BANK.set_exp(av_id, amounts, force)


static func finish_reward(fight_id: int) -> void:
	var net := live()
	if net == null:
		return
	net._finish_reward(fight_id)


static func ask_fight(district: int, slug: String, cog_id: int, toon_name: String, hp: int, max_hp: int) -> void:
	var net := live()
	if net == null:
		return
	net._ask_fight(district, slug, cog_id, toon_name, hp, max_hp)


static func ask_factory(district: int, cog_id: int, where: Vector3, yaw: float, toon_name: String, hp: int, max_hp: int) -> void:
	var net := live()
	if net == null:
		return
	net._ask_factory(district, cog_id, where, yaw, toon_name, hp, max_hp)


static func ask_factory_switch(trip: int, kind: int, ent_id: int, on: bool) -> void:
	var net := live()
	if net == null or not networked():
		return
	net._ask_factory_switch(trip, kind, ent_id, on)


static func boarding_act(action: String, payload: Dictionary) -> void:
	var net := live()
	if net == null:
		return
	if is_authority():
		net._boarding_act(peer_id(), action, payload)
		return
	if net._role == "client":
		net._request_boarding_act.rpc_id(1, action, payload)


## Mints, D.A. offices and golf courses. facility_trips.gd reads these.
static func facility_act(action: String, payload: Dictionary) -> void:
	var net := live()
	if net == null:
		return
	if is_authority():
		net._facility_act(peer_id(), action, payload)
		return
	if net._role == "client":
		net._request_facility_act.rpc_id(1, action, payload)


static func factory_act(action: String, payload: Dictionary) -> void:
	var net := live()
	if net == null:
		return
	if is_authority():
		net._factory_act(peer_id(), action, payload)
		return
	if net._role == "client":
		net._request_factory_act.rpc_id(1, action, payload)


static func ask_board(district: int, slug: String, block: int, toon_name: String, hp: int, max_hp: int) -> void:
	var net := live()
	if net == null:
		return
	net._ask_board(district, slug, block, toon_name, hp, max_hp)


static func ask_hop(district: int, slug: String, block: int) -> void:
	var net := live()
	if net == null:
		return
	net._ask_hop(district, slug, block)


static func ask_next(district: int, slug: String, block: int) -> void:
	var net := live()
	if net == null:
		return
	net._ask_next(district, slug, block)


static func ask_floor_hop(district: int, slug: String, block: int) -> void:
	var net := live()
	if net == null:
		return
	net._ask_floor_hop(district, slug, block)


static func ask_gag(fight_id: int, track: int, level: int, target: int, the_exp: int, locked := true) -> void:
	var net := live()
	if net == null:
		return
	net._ask_gag(fight_id, track, level, target, the_exp, locked)


func _request_suits(district: int, slug: String, peer := 0) -> void:
	if is_authority():
		var traffic := get_node_or_null("/root/StreetTraffic")
		var who := peer if peer > 0 else ToonNet.peer_id()
		if traffic != null and traffic.has_method("ensure"):
			traffic.call("ensure", district, slug, who)
		if traffic != null and traffic.has_method("ensure_buildings"):
			traffic.call("ensure_buildings", district, slug)
		var channel := "suits:%d:%s" % [district, slug]
		if peer > 0 and _peers.has(peer) and _street_cogs(channel) and String(_street_watch.get(peer, "")) != channel:
			_street_watch[peer] = channel
			if _states.has(channel):
				_receive_state.rpc_id(peer, channel, _states[channel])
		return
	if _role == "client":
		var wanted := "suits:%d:%s" % [district, slug]
		if wanted != _watching and _street_cogs(wanted):
			# What is left from the last visit is where those Cogs used to be.
			_watching = wanted
			_states.erase(wanted)
		_request_street.rpc_id(1, district, slug)


## A street can take longer to load than the 5 seconds the link waits by default,
## and the player was dropped on the way in.
func _be_patient(id: int) -> void:
	var link := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if link == null:
		return
	var other := link.get_peer(id)
	if other != null:
		other.set_timeout(32, 30000, 60000)


func _on_peer(id: int) -> void:
	# peer_connected also fires on a client, and the new peer is the server.
	# Those welcome calls are authority-only, so a client must not send them.
	if not multiplayer.is_server():
		return
	_be_patient(id)
	_peers[id] = _here
	_recount()
	if _dedicated:
		print("Peer %d joined %s. %d connected." % [id, _district_phrase(_here), _peers.size()])
	_broadcast()
	districts_changed.emit()
	_publish_clock()
	_receive_districts.rpc_id(id, _pack_rows())
	# This goes first, so their game knows it can send the short form.
	_states[_WIRE.CHANNEL] = {"steps": 1}
	for channel in _states.keys():
		if _street_cogs(String(channel)):
			continue
		var state: Dictionary = _states[channel]
		_receive_state.rpc_id(id, String(channel), state)
	_join_result.rpc_id(id, _here, "")
	var social := ToonSocial.live()
	if social != null:
		social.expect_hello(id)


func _on_peer_gone(id: int) -> void:
	var who := _peer_label(id)
	_peers.erase(id)
	_street_watch.erase(id)
	_wire.drop(id)
	_avatars.erase(id)
	_recount()
	if _dedicated:
		print("%s disconnected. %d still connected." % [who, _peers.size()])
	_broadcast()
	districts_changed.emit()
	_see_off(id)
	_keep_home(id, {})
	MiniGolf.drop_peer(id)
	var parties := get_node_or_null("PartyBoard")
	if parties != null:
		parties.call("drop", id)
	_tell_race(id, "drop", {})
	_clear_trolley_peer(id)
	# Every game hears about this. Only the district may take the rider off, since a game
	# that asks gets taken off itself.
	if is_authority():
		_leave_trolley(id)
	_clear_picnic_peer(id)
	var factory := get_node_or_null("/root/StreetTraffic/FactoryBoard")
	if factory != null and factory.has_method("drop"):
		factory.call("drop", id)
	var trips := get_node_or_null("/root/StreetTraffic/FacilityTrips")
	if trips != null:
		trips.call("drop", id)
	var party := get_node_or_null("/root/StreetTraffic/BoardingParty")
	if party != null and party.has_method("drop"):
		party.call("drop", id)


func _peer_label(id: int) -> String:
	var state: Dictionary = _states.get("toon:%d" % id, {})
	var toon_name := String(state.get("name", "")).strip_edges()
	if toon_name == "":
		return "Peer %d" % id
	return "%s (peer %d)" % [toon_name, id]


func _district_phrase(id: int) -> String:
	if id == WELCOME_VALLEY:
		return "Welcome Valley"
	return "the %s District" % _name_of(id)


func _print_move(peer: int, previous: int, id: int) -> void:
	var who := _peer_label(peer)
	if previous < 0:
		print("%s entered %s." % [who, _district_phrase(id)])
		return
	print("%s left %s and entered %s." % [who, _district_phrase(previous), _district_phrase(id)])


func _on_connected() -> void:
	_be_patient(1)
	_lost = false
	_launch_joined = true
	_role = "client"
	_states.erase(_WIRE.CHANNEL)
	_wire.start_over()
	_claims_sent.clear()
	_forget_clock()
	var social := ToonSocial.live()
	if social != null:
		social.hello()
	if not _rejoining:
		return
	_rejoining = false
	if _notice != null:
		_notice.call("hide_notice")
	claim_toon()
	_return_to_place()


func _on_failed() -> void:
	_role = "offline"
	multiplayer.multiplayer_peer = null
	if _launch == "join":
		_launch = ""
		_launch_joined = false
		if _launch_error == "":
			_launch_error = "Could not reach that server. Check the address, the UDP port, and that the host is still running."
	if not _rejoining:
		return
	_rejoining = false
	_lost = true
	_show_disconnect(0)


func _on_dropped() -> void:
	# Reconnect closes the old link. That close is not another outage.
	if _suppress_drop:
		return
	var was_client := _role == "client"
	var code := _boot_code
	var voluntary := _voluntary
	_boot_code = 0
	_voluntary = false
	_forget_holidays(was_client)
	# An unexpected drop must not turn this process into the district AI
	# while the lost-connection dialog is waiting for an answer.
	_role = "offline"
	if was_client and not voluntary:
		_lost = true
	_peers.clear()
	multiplayer.multiplayer_peer = null
	_recount()
	districts_changed.emit()
	var gone: PackedStringArray = []
	for key in _states.keys():
		var channel := String(key)
		if channel.begins_with("toon:"):
			gone.append(channel)
	for channel in gone:
		_states.erase(channel)
		state_changed.emit(channel)
	if was_client and not voluntary:
		_show_disconnect(code)


func _exit_tree() -> void:
	_BOOSTS.keep()
	preload("res://scenes/net/safe_file.gd").finish()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_request_shutdown()


func _request_shutdown() -> void:
	if _shutdown_started:
		if not _dedicated and _role != "host":
			get_tree().quit()
		return
	_shutdown_started = true
	# Closing the window sends the Toon off through the hole too. Closing it again won't wait.
	if not _dedicated:
		var scene := get_tree().current_scene
		var toon := scene.get_node_or_null("PlaygroundToon") if scene != null else null
		if toon != null and toon.has_method("quit_by_hole"):
			await toon.call("quit_by_hole")
	if _role == "host" and not _reset_told and multiplayer.multiplayer_peer != null and not _peers.is_empty():
		_reset_told = true
		_voluntary = true
		if _dedicated:
			print("District closing. Telling connected toons.")
		_boot.rpc(153)
		_quit_after_boot()
		return
	get_tree().quit()


func _quit_after_boot() -> void:
	await get_tree().create_timer(0.5).timeout
	if is_inside_tree():
		get_tree().quit()


func _show_disconnect(code: int) -> void:
	if _notice != null:
		_notice.call("show_reason", code)


func _retry_connect() -> void:
	_lost = false
	# Drop the old link before opening another, without showing this dialog again.
	_suppress_drop = true
	_voluntary = true
	_role = "offline"
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer = null
	_voluntary = false
	if _last_address == "":
		get_tree().quit()
		return
	_rejoining = true
	var result := _join_server(_last_address, _last_port)
	if not result.begins_with("Joining"):
		_rejoining = false
		_suppress_drop = false
		_show_disconnect(0)
		return
	_release_suppress()


func _release_suppress() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if _rejoining:
		_suppress_drop = false


func _leave_after_drop() -> void:
	get_tree().quit()


func _return_to_place() -> void:
	var scene := get_tree().current_scene
	if scene == null:
		return
	var path := scene.scene_file_path
	if path.is_empty() or path.ends_with("pick_a_toon.tscn"):
		return
	_TOON.teleport_in = true
	_TOON.portal_in = true
	if path.begins_with("res://scenes/streets/"):
		_keep_street_spot(scene as Node3D, path)
	ToonLoading.change_to(path)


## A street has no arrival spots of its own, so the Toon comes back to where they stood, or
## outside the Cog building they were in.
func _keep_street_spot(scene: Node3D, path: String) -> void:
	var toon := scene.get_node_or_null("PlaygroundToon") if scene != null else null
	if toon == null:
		return
	var feet: Vector3 = toon.call("battle_point")
	var heading := float(toon.call("facing"))
	var building := scene.get_node_or_null("CogBuilding")
	var out: Vector4 = building.call("way_out") if building != null else Vector4.INF
	if out != Vector4.INF:
		feet = Vector3(out.x, out.y, out.z)
		heading = out.w
	var safe := preload("res://scenes/streets/safe_spot.gd")
	if safe.floor_at(scene.get_world_3d().direct_space_state, feet) == Vector3.INF:
		return
	ToonSocial.visit_on = true
	ToonSocial.visit_scene = path
	ToonSocial.visit_point = safe.beside(scene, feet, heading)
	ToonSocial.visit_beside = false
	ToonSocial.visit_heading = heading


func _ready_toon_spawner() -> void:
	_puppet_root = Node3D.new()
	_puppet_root.name = "RemotePuppets"
	add_child(_puppet_root)
	_toon_spawner = MultiplayerSpawner.new()
	_toon_spawner.name = "ToonSpawner"
	_toon_spawner.spawn_path = NodePath("..")
	_toon_spawner.spawn_limit = 128
	_puppet_root.add_child(_toon_spawner)
	_toon_spawner.spawn_function = _spawn_toon


func _spawn_toon(data: Variant) -> Node:
	var state: Dictionary = {}
	if data is Dictionary:
		state = data as Dictionary
	var peer := int(state.get("peer", 0))
	var node := Node3D.new()
	node.name = "ToonPuppet%d" % peer
	node.set_script(load("res://scenes/toons/toon_puppet.gd"))
	node.set_meta("peer", peer)
	node.set_meta("state", state)
	node.set_meta("self_puppet", peer == peer_id())
	return node


func _ensure_toon_puppet(channel: String, state: Dictionary) -> void:
	if _toon_spawner == null or multiplayer.multiplayer_peer == null:
		return
	var peer := channel.trim_prefix("toon:").to_int()
	if peer <= 0 or _toon_puppets.has(peer):
		return
	var payload: Dictionary = state.duplicate(true)
	payload["peer"] = peer
	_toon_spawner.spawn(payload)
	var born := _puppet_root.get_node_or_null("ToonPuppet%d" % peer)
	if born != null:
		_toon_puppets[peer] = born


func _release_toon_puppet(id: int) -> void:
	if multiplayer.multiplayer_peer == null or not multiplayer.is_server():
		_toon_puppets.erase(id)
		return
	var found: Variant = _toon_puppets.get(id)
	_toon_puppets.erase(id)
	var node := found as Node
	if node != null and is_instance_valid(node):
		node.queue_free()


## A Toon who quit or lost the connection. Their own game is gone, so the district plays the
## hole for them, and everyone nearby sees them jump in before they disappear.
func _see_off(id: int) -> void:
	_heard.erase(id)
	if not _wave_off(id):
		_drop_toon(id)
		return
	await get_tree().create_timer(_SEE_OFF_TIME).timeout
	if is_inside_tree() and not _peers.has(id):
		_drop_toon(id)


## False when nobody would see it.
func _wave_off(id: int) -> bool:
	var channel := "toon:%d" % id
	var state: Dictionary = _states.get(channel, {})
	if _role != "host" or state.is_empty() or bool(state.get("ghost", false)) or bool(state.get("hidden", false)):
		return false
	var leaving := state.duplicate()
	# Nobody can visit or whisper to them any more.
	leaving["av"] = 0
	if String(state.get("anim", "")) != "teleport":
		leaving["anim"] = "teleport"
		leaving["clip_pose"] = 0.0
		leaving["speed"] = 0.0
		leaving["fishing"] = false
		leaving["pose"] = -1.0
		leaving["door_stamp"] = 0
		_wire.unbase(id)
		_store(channel, leaving)
	return true


## A game that crashed says nothing, and the link only gives up on it after half a minute or
## more. A Toon standing in the open reports in several times a second, so a long silence is
## enough. If the game was only stuck, its next word puts the Toon straight back.
func _tick_silence(delta: float) -> void:
	_silence_wait -= delta
	if _silence_wait > 0.0 or _role != "host":
		return
	_silence_wait = 0.5
	var the_now := Time.get_ticks_msec()
	for id: int in _heard.keys():
		if the_now - int(_heard[id]) < _SILENCE:
			continue
		_heard.erase(id)
		var state: Dictionary = _states.get("toon:%d" % id, {})
		if String(state.get("anim", "")) in _QUIET_ANIMS:
			continue
		if not _wave_off(id) and bool(state.get("hidden", false)):
			# Nobody would see them leave, but nobody can reach them either.
			var gone := state.duplicate()
			gone["av"] = 0
			_wire.unbase(id)
			_store("toon:%d" % id, gone)


## Picking or making a Toon is not being in the game, so those screens stay silent.
func _tick_still_here() -> void:
	if _role != "client" or _own_card.is_empty() or Time.get_ticks_msec() - _own_at < _STILL_HERE:
		return
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path == "" or int(_own_card.get("av", 0)) != ToonRoster.avatar_id():
		return
	if scene.scene_file_path.get_file() in ["pick_a_toon.tscn", "make_a_toon.tscn"]:
		return
	var card := _own_card.duplicate()
	if get_tree().get_first_node_in_group("remote_toons") == null:
		# They are not standing where they last walked any more.
		var place := preload("res://scenes/estate/estate_visit.gd").place_key(scene.scene_file_path)
		card["place"] = place
		card["spot"] = place.get_slice("?", 0).get_file().get_basename().replace("_", " ")
		card["district"] = district_id()
		card["district_name"] = district_name()
		card["upstairs"] = false
		card["hidden"] = true
		card["anim"] = "neutral"
		card["clip_pose"] = -1.0
		card["speed"] = 0.0
	submit("toon:%d" % peer_id(), card)


func _drop_toon(id: int) -> void:
	_release_toon_puppet(id)
	var channel := "toon:%d" % id
	if not _states.has(channel):
		return
	_states.erase(channel)
	state_changed.emit(channel)
	if _role == "host":
		_clear_state.rpc(channel)


@rpc("any_peer", "reliable")
func _request_join(id: int) -> void:
	if not is_authority():
		return
	var peer := multiplayer.get_remote_sender_id()
	var reason := _take_seat(peer, id)
	if reason != "":
		_join_result.rpc_id(peer, id, reason)
		return
	_join_result.rpc_id(peer, id, "")


@rpc("authority", "reliable")
func _boot(code: int) -> void:
	if is_authority():
		return
	_boot_code = code
	if _role != "client" or _voluntary:
		return
	# The district is closing now. The socket may still look open for a moment.
	_lost = true
	_show_disconnect(code)


@rpc("authority", "reliable")
func _join_result(id: int, reason: String) -> void:
	if is_authority():
		return
	if reason != "":
		district_rejected.emit(reason)
		return
	if id == WELCOME_VALLEY:
		if not _welcome:
			_parent = _here
		_welcome = true
	else:
		_welcome = false
		_here = id
		_parent = id
	districts_changed.emit()
	district_seated.emit(id)
	claim_toon()
	# After a dropped connection the server no longer knows which street this is.
	if _watching != "":
		_request_street.rpc_id(1, int(_watching.get_slice(":", 1)), _watching.get_slice(":", 2))


@rpc("authority", "reliable")
func _receive_districts(rows: Array) -> void:
	if is_authority():
		return
	var next: Array[Dictionary] = []
	for item in rows:
		if item is Dictionary:
			next.append(item)
	if next.is_empty():
		return
	_districts = next
	districts_changed.emit()


@rpc("authority", "reliable")
func _receive_state(channel: String, state: Dictionary) -> void:
	if is_authority():
		return
	if channel.begins_with(_STREET_STEP):
		_apply_street_step(channel.trim_prefix(_STREET_STEP), state)
		return
	if channel == _WIRE.AGAIN:
		_wire.start_over()
		return
	if channel.begins_with(_WIRE.STEP):
		channel = channel.trim_prefix(_WIRE.STEP)
		if not _states.has(channel):
			return
		state = _WIRE.merged(_states[channel], state)
	_states[channel] = state
	if channel == "clock":
		_apply_clock(state)
	state_changed.emit(channel)


func _tick_clock(delta: float) -> void:
	if _role == "host":
		_clock_wait -= delta
		if _clock_wait > 0.0:
			return
		_clock_wait = 30.0
		_publish_clock()
		return
	if _role != "client":
		return
	if multiplayer.multiplayer_peer == null:
		return
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_clock_age += delta
	# TimeManager resyncs every half hour, and gives up on a sample wider than a second.
	if _clock_known and _clock_uncertainty <= 1.0 and _clock_age < 1800.0:
		return
	_clock_wait -= delta
	if _clock_wait > 0.0:
		return
	_clock_wait = 2.0
	_request_clock.rpc_id(1, Time.get_unix_time_from_system())


func _forget_clock() -> void:
	_clock_known = false
	_clock_uncertainty = 30.0
	_clock_age = 0.0
	_clock_wait = 0.0


## Seconds to add to a UTC timestamp so its calendar fields are this machine's
## wall clock. The bias follows daylight time because it is read from the clock.
func _zone_seconds() -> float:
	var unix := Time.get_unix_time_from_system()
	var local := Time.get_datetime_dict_from_system()
	var as_utc := Time.get_unix_time_from_datetime_dict({
		"year": int(local.get("year", 0)),
		"month": int(local.get("month", 0)),
		"day": int(local.get("day", 0)),
		"hour": int(local.get("hour", 0)),
		"minute": int(local.get("minute", 0)),
		"second": int(local.get("second", 0)),
	})
	return snappedf(as_utc - unix, 60.0)


func _publish_clock() -> void:
	if _role != "host":
		return
	_store("clock", {
		"unix": Time.get_unix_time_from_system(),
		"zone": _zone_seconds(),
	})


func _apply_clock(state: Dictionary) -> void:
	_clock_zone = float(state.get("zone", _clock_zone))
	# A one-way broadcast is late by the whole delivery time. It only fills in
	# until the round trip has a tighter sample.
	if _clock_known:
		return
	var host_unix := float(state.get("unix", 0.0))
	if host_unix <= 0.0:
		return
	_clock_skew = host_unix - Time.get_unix_time_from_system()
	_clock_uncertainty = 30.0
	_clock_known = true


## Its own channel, and unreliable, so a suit snapshot cannot hold the clock in line.
@rpc("any_peer", "call_remote", "unreliable", 2)
func _request_clock(sent: float) -> void:
	if not is_authority():
		return
	_clock_sample.rpc_id(multiplayer.get_remote_sender_id(), sent, Time.get_unix_time_from_system(), _zone_seconds())


@rpc("authority", "call_remote", "unreliable", 2)
func _clock_sample(sent: float, server_unix: float, zone: float) -> void:
	if is_authority():
		return
	var end := Time.get_unix_time_from_system()
	var trip := end - sent
	if trip < 0.0 or trip > 5.0:
		return
	var uncertainty := trip * 0.5
	var due := _clock_age >= 1800.0 and uncertainty <= 1.0
	var better := not _clock_known or uncertainty < _clock_uncertainty
	_clock_zone = zone
	if not better and not due:
		return
	# The server stamped its clock halfway through the trip.
	_clock_skew = server_unix - (sent + uncertainty)
	_clock_uncertainty = uncertainty
	_clock_known = true
	_clock_age = 0.0


@rpc("any_peer", "reliable")
func _set_trolley(game_id: int) -> void:
	if is_authority():
		_keep_trolley(multiplayer.get_remote_sender_id(), game_id)


@rpc("any_peer", "reliable")
func _picnic_act(table: int, action: String, payload: Dictionary) -> void:
	if not is_authority():
		return
	_picnic(multiplayer.get_remote_sender_id(), table, action, payload)


@rpc("any_peer", "reliable")
func _request_trolley_seat(place: String, district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_claim_trolley_seat(place, sender, district)


@rpc("any_peer", "reliable")
func _release_trolley_seat_rpc(place: String, district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_release_trolley_seat(place, sender, district)


@rpc("any_peer", "reliable")
func _request_cogdo(district: int, slug: String, run_id: int, op: String, suit: int, x: float, y: float, h: float) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	_cogdo_act(sender, district, slug, run_id, op, suit, x, y, h)


@rpc("any_peer", "reliable")
func _request_trolley_clock(place: String, district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_join_trolley_clock(place, district)


@rpc("any_peer", "reliable")
func _clear_trolley_clock_rpc(place: String, district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_clear_trolley_clock(place, district)


@rpc("any_peer", "reliable")
func _request_trolley_skip(district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_vote_trolley_skip(sender)


@rpc("any_peer", "reliable")
func _request_trolley_ready(district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_vote_trolley_ready(sender)


@rpc("any_peer", "reliable")
func _request_trolley_again() -> void:
	if is_authority():
		_again_trolley(multiplayer.get_remote_sender_id())


@rpc("any_peer", "reliable")
func _request_trolley_leave() -> void:
	if is_authority():
		_leave_trolley(multiplayer.get_remote_sender_id())


@rpc("any_peer", "reliable")
func _request_trolley(avoid: int, district: int, players: int, party: Array) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_begin_trolley(avoid, sender, district, players, party)


static func note_cannon(yaw: float, pitch: float) -> void:
	var net := live()
	if net != null:
		net._note_cannon(yaw, pitch)


static func note_minigame(kind: String, value: int) -> void:
	var net := live()
	if net != null:
		net._note_minigame(kind, value)


static func minigame_state() -> Dictionary:
	var net := live()
	if net == null:
		return {}
	var state: Dictionary = net.latest(minigame_channel())
	# What the last game left behind stays here until somebody in the new game speaks.
	if int(state.get("round", -1)) != int(trolley_row().get("stamp", 0)):
		return {}
	return state


## Tells everyone in this toon's game that something happened. The host puts every note in one
## order, so all the screens agree on who was first. Only riders of the same game hear it.
static func tell_game(note: Array) -> void:
	var net := live()
	if net == null:
		return
	if net._role == "client":
		net._request_game_note.rpc_id(1, note)
	else:
		net._tell_game(net.peer_id(), note)


## Everything told so far in this game, oldest first. Each entry is [peer, note].
static func game_log(stamp: int) -> Array:
	var net := live()
	return net._game_log if net != null and net._game_log_stamp == stamp else []


func _tell_game(peer: int, note: Array) -> void:
	if note.size() > 12 or var_to_bytes(note).size() > 512:
		return
	var row := latest(_ride_of(peer))
	var stamp := int(row.get("stamp", 0))
	for rider in trolley_left(row):
		if rider == peer_id():
			_hear_game_note(stamp, peer, note)
		elif _peers.has(rider):
			_hear_game_note.rpc_id(rider, stamp, peer, note)


@rpc("any_peer", "reliable")
func _request_game_note(note: Array) -> void:
	if is_authority():
		_tell_game(multiplayer.get_remote_sender_id(), note)


@rpc("authority", "reliable")
func _hear_game_note(stamp: int, peer: int, note: Array) -> void:
	if stamp < _game_log_stamp:
		return
	if stamp > _game_log_stamp:
		_game_log_stamp = stamp
		_game_log = []
	_game_log.append([peer, note])


static func minigame_channel() -> String:
	var net := live()
	return net._mg_channel(net.peer_id()) if net != null else ""


func _mg_channel(peer: int) -> String:
	return _side_of(_ride_of(peer), "mgplay")


func _note_minigame(kind: String, value: int, district: int = -1, peer: int = -1) -> void:
	if district < 0:
		district = district_id()
	if not is_authority():
		if _role == "client":
			_request_minigame.rpc_id(1, kind, value, district)
		return
	if peer < 0:
		peer = _self_peer()
	if _ride_of(peer) == "":
		return
	var stamp := int(latest(_ride_of(peer)).get("stamp", 0))
	var state := latest(_mg_channel(peer)).duplicate(true)
	if int(state.get("round", -1)) != stamp:
		state = {"round": stamp, "it": -1, "taken": [], "photos": {}, "film": [], "tracks": {}, "tugs": {}, "line": 0, "tow": 0}
	if kind == "it":
		var current := int(state.get("it", -1))
		if current < 0 or current == peer:
			state["it"] = value
	elif kind == "take":
		var taken: Array = []
		var raw: Variant = state.get("taken", [])
		if raw is Array:
			taken = (raw as Array).duplicate()
		# Catching can drop more than a hundred objects. 64 cut off the later fruit.
		if value >= 0 and value < 256 and not taken.has(value):
			taken.append(value)
		state["taken"] = taken
	elif kind == "photo":
		# Photo Fun. The value is the assignment slot times ten plus the star count.
		var slot := int(value / 10)
		var stars := value % 10
		var photos: Dictionary = {}
		var raw_photos: Variant = state.get("photos", {})
		if raw_photos is Dictionary:
			photos = (raw_photos as Dictionary).duplicate()
		if slot >= 0 and slot < 5 and stars >= 1 and stars <= 5:
			var key := str(slot)
			var stored := 0
			var existing: Variant = photos.get(key, {})
			if existing is Dictionary:
				stored = int((existing as Dictionary).get("score", 0))
			if stars > stored:
				photos[key] = {"score": stars, "by": peer}
		state["photos"] = photos
	elif kind == "film":
		# Photo Fun. This player has used their last frame.
		var outs: Array = []
		var raw_film: Variant = state.get("film", [])
		if raw_film is Array:
			outs = (raw_film as Array).duplicate()
		if not outs.has(peer):
			outs.append(peer)
		state["film"] = outs
	elif kind == "track" or kind == "trackend":
		# Trolley Tracks. A vote is the round times 65536, plus the votes times 2, plus the direction.
		# Offline play files the toon as peer 1 on the trolley, and this process as 0.
		if peer <= 0:
			peer = peer_id()
		var book: Dictionary = {}
		var raw_book: Variant = state.get("tracks", {})
		if raw_book is Dictionary:
			book = (raw_book as Dictionary).duplicate(true)
		var choices: Dictionary = {}
		var raw_choices: Variant = book.get("choices", {})
		if raw_choices is Dictionary:
			choices = (raw_choices as Dictionary).duplicate()
		var vote_round := value
		if kind == "track":
			vote_round = value >> 16
			if int(book.get("vote", -1)) != vote_round and not choices.has("%d:%d" % [vote_round, peer]):
				choices["%d:%d" % [vote_round, peer]] = _spend_votes(peer, value & 0xffff)
		book["choices"] = choices
		var party := trolley_left(latest(_ride_of(peer)))
		if party.is_empty():
			party.append(peer)
		var the_ready := kind == "trackend"
		if not the_ready:
			the_ready = true
			for member in party:
				if not choices.has("%d:%d" % [vote_round, member]):
					the_ready = false
					break
		if the_ready and int(book.get("vote", -1)) != vote_round:
			var up := 0
			var down := 0
			var peers: Array[int] = []
			var counts: Array[int] = []
			var dirs: Array[int] = []
			for member in party:
				var packed := int(choices.get("%d:%d" % [vote_round, member], 0))
				var spent := int(packed / 2)
				var way := packed % 2
				if way == 0:
					up += spent
				else:
					down += spent
				peers.append(member)
				counts.append(spent)
				dirs.append(way)
			var go := 0
			var reason := 0
			if down > up:
				go = 1
			elif up == down:
				go = 0 if (vote_round + stamp) % 2 == 0 else 1
				reason = 2
			book["vote"] = vote_round
			book["dir"] = go
			book["reason"] = reason
			book["peers"] = peers
			book["counts"] = counts
			book["dirs"] = dirs
		state["tracks"] = book
	elif kind == "tracknext":
		# The tunnel Trolley Tracks reached. The next round plays its game.
		var ride := latest(_ride_of(peer)).duplicate(true)
		if value != _TRACKS and _TROLLEY.has(value) and int(ride.get("next", 0)) != value:
			ride["next"] = value
			publish(_ride_of(peer), ride)
		return
	elif kind == "tug":
		# Tug-of-War. Low 5 bits are the key rate. The rest is force times 10.
		var pulls: Dictionary = {}
		var raw_pulls: Variant = state.get("tugs", {})
		if raw_pulls is Dictionary:
			pulls = (raw_pulls as Dictionary).duplicate()
		pulls[str(peer)] = value
		state["tugs"] = pulls
	elif kind == "line":
		# The first rider owns the rope. The value packs both sides and the cog.
		if _tug_leader(peer):
			state["line"] = value
	elif kind == "tow":
		if _tug_leader(peer):
			state["tow"] = clampi(value, 0, 3)
	publish(_mg_channel(peer), state)


## Takes the votes a toon just cast out of its purse. Nobody can spend more than they have.
func _spend_votes(peer: int, packed: int) -> int:
	var channel := _ride_of(peer)
	var row := latest(channel).duplicate(true)
	var votes: Dictionary = row.get("votes", {})
	var held := int(votes.get(str(_rider(peer)), TRACK_VOTES))
	var spent := mini(packed >> 1, held)
	votes[str(_rider(peer))] = held - spent
	row["votes"] = votes
	publish(channel, row)
	return spent * 2 + packed % 2


func _tug_leader(peer: int) -> bool:
	# The next rider takes over the rope when the first one leaves.
	var here := trolley_left(latest(_ride_of(peer)))
	return here[0] == _rider(peer) if not here.is_empty() else peer == _self_peer()


func _note_cannon(yaw: float, pitch: float, district: int = -1, peer: int = -1) -> void:
	if district < 0:
		district = district_id()
	if not is_authority():
		if _role == "client":
			_request_cannon_aim.rpc_id(1, yaw, pitch, district)
		return
	if peer < 0:
		peer = _self_peer()
	var stamp := int(latest(_ride_of(peer)).get("stamp", 0))
	var state := latest(_mg_channel(peer)).duplicate(true)
	if int(state.get("round", -1)) != stamp:
		state = {"round": stamp, "it": -1, "taken": [], "aims": {}}
	var aims: Dictionary = {}
	var raw: Variant = state.get("aims", {})
	if raw is Dictionary:
		aims = (raw as Dictionary).duplicate()
	aims[str(peer)] = [yaw, pitch]
	state["aims"] = aims
	publish(_mg_channel(peer), state)


@rpc("any_peer", "unreliable_ordered")
func _request_cannon_aim(yaw: float, pitch: float, district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_note_cannon(yaw, pitch, district, sender)


@rpc("any_peer", "reliable")
func _request_minigame(kind: String, value: int, district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_note_minigame(kind, value, district, sender)


@rpc("any_peer", "reliable")
func _submit_trolley(score: int, pouch: int, limit: int, district: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_finish_trolley(score, pouch, limit, sender)


@rpc("any_peer", "reliable")
func _request_building(district: int, slug: String, mode: String, plan: Dictionary) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_ask_building(district, slug, mode, plan)


@rpc("any_peer", "reliable")
func _request_summon(district: int, slug: String, query: String, level: int, x: float, y: float, z: float) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_ask_summon(district, slug, query, level, Vector3(x, y, z))


@rpc("any_peer", "reliable")
func _share_dev(kind: String, state: Dictionary) -> void:
	if not is_authority():
		return
	if kind != "gags" and kind != "cogs" and kind != "rules" and kind != "boss" and kind != "fireworks" and kind != "catalog":
		return
	_store("dev:" + kind, state)


@rpc("any_peer", "reliable")
func _share_home(state: Dictionary) -> void:
	if is_authority():
		_keep_home(multiplayer.get_remote_sender_id(), state)


func _keep_home(peer: int, state: Dictionary) -> void:
	var channel := "home:%d" % peer
	if not state.is_empty():
		# The card is for the Toon this player is, whatever it says.
		if peer != peer_id() and int(_avatars.get(peer, state.get("av", 0))) != int(state.get("av", 0)):
			return
		_store(channel, state)
		return
	if not _states.has(channel):
		return
	_states.erase(channel)
	state_changed.emit(channel)
	if _role == "host":
		_clear_state.rpc(channel)


@rpc("any_peer", "reliable")
func _home_act(peer: int, kind: String, state: Dictionary) -> void:
	if is_authority():
		_pass_home_act(multiplayer.get_remote_sender_id(), peer, kind, state)


## Only between two Toons on one estate, in the yard or the house.
func _pass_home_act(from: int, to: int, kind: String, state: Dictionary) -> void:
	var mine := String(latest("toon:%d" % from).get("place", ""))
	var theirs := String(latest("toon:%d" % to).get("place", ""))
	if not mine.contains("?home=") or mine.get_slice("?home=", 1) != theirs.get_slice("?home=", 1):
		return
	if to == peer_id():
		home_note.emit(from, kind, state)
	elif _peers.has(to):
		_home_noted.rpc_id(to, from, kind, state)


@rpc("authority", "reliable")
func _home_noted(from: int, kind: String, state: Dictionary) -> void:
	home_note.emit(from, kind, state)


@rpc("any_peer", "reliable")
func _minigolf_act(kind: String, a: int, b: float, c: float) -> void:
	if not is_authority():
		return
	MiniGolf.act(multiplayer.get_remote_sender_id(), kind, a, b, c)


@rpc("any_peer", "reliable")
func _race_act(kind: String, state: Dictionary) -> void:
	if not is_authority():
		return
	_tell_race(multiplayer.get_remote_sender_id(), kind, state)


@rpc("any_peer", "reliable")
func _ask_invasion(district: int, wish: Dictionary) -> void:
	if not is_authority() or not district_rows().any(func(row: Dictionary) -> bool: return int(row.get("id", 0)) == district):
		return
	# The invasion words act on the district this process sits in.
	var seat := _here
	var valley := _welcome
	_here = district
	_welcome = false
	_HOLIDAYS.grant(wish)
	_here = seat
	_welcome = valley


@rpc("any_peer", "reliable")
func _set_holidays(ids: Array) -> void:
	if not is_authority():
		return
	var clean: Array = []
	for item: Variant in ids:
		if (item is int or item is float) and _HOLIDAYS.known(int(item)) and not clean.has(int(item)):
			clean.append(int(item))
	_store("holidays", {"ids": clean})
	_HOLIDAYS.save_holidays()


## Nothing may get lost here, because what did not change is not sent again.
@rpc("any_peer", "reliable")
func _submit_state(channel: String, state: Dictionary) -> void:
	if not is_authority() or not (channel.begins_with("toon:") or channel == _WIRE.WHOLE or channel == _WIRE.STEP):
		return
	var peer := multiplayer.get_remote_sender_id()
	_heard[peer] = Time.get_ticks_msec()
	var card := _wire.incoming(peer, channel, state, _states.get("toon:%d" % peer, {}))
	if card.is_empty():
		_receive_state.rpc_id(peer, _WIRE.AGAIN, {})
		return
	_store("toon:%d" % peer, card)


@rpc("authority", "reliable")
func _clear_state(channel: String) -> void:
	if is_authority():
		return
	_states.erase(channel)
	state_changed.emit(channel)


## The toontorial writes the book and SpeedChat into the journal after the
## first claim. A stored row from that first claim must not win over them.
func _journal_behind(incoming: Dictionary, kept: Dictionary) -> bool:
	if bool(kept.get("has_book", false)) and not bool(incoming.get("has_book", false)):
		return true
	if bool(kept.get("met_flippy", false)) and not bool(incoming.get("met_flippy", false)):
		return true
	var incoming_done: Array = incoming.get("done", [])
	var kept_done: Array = kept.get("done", [])
	return kept_done.size() > incoming_done.size()


func _accept_claim(peer: int, av_id: int, record: Dictionary) -> void:
	if av_id <= 0:
		return
	_avatars[peer] = av_id
	_BOOSTS.hear(av_id, record.get("boosts"))
	var kept := _BANK.recall(av_id)
	record = _BANK.prefer_laff(_BANK.merge_exp(av_id, record), kept)
	# The first claim, at the start of the toontorial, stores a journal from
	# before Harry and Flippy. A later claim has to keep the copy that actually
	# has the book and SpeedChat, not replay that empty row over the file.
	# Once the journals match, this visit's gags and experience are the newer
	# copy. Leaving them out put the old experience back on the next playground.
	if kept.is_empty() or not _journal_behind(record, kept):
		_BANK.store(av_id, record)
		kept = _BANK.recall(av_id)
	else:
		_BANK.set_exp(av_id, record.get("exp", []))
		_BANK.set_organic(av_id, record.get("organic", []))
		kept = _BANK.recall(av_id)
	var local := false
	if multiplayer.multiplayer_peer == null:
		local = true
	elif peer == multiplayer.get_unique_id():
		local = true
	if local:
		_BANK.apply(kept)
		return
	_claim_result.rpc_id(peer, kept)


@rpc("any_peer", "reliable")
func _claim_toon(av_id: int, record: Dictionary) -> void:
	if not is_authority():
		return
	_accept_claim(multiplayer.get_remote_sender_id(), av_id, record)


@rpc("any_peer", "reliable")
func _keep_toon(record: Dictionary) -> void:
	if not is_authority() or not (record is Dictionary):
		return
	var sender := multiplayer.get_remote_sender_id()
	# The record says whose it is. After a change of Toons the last one claimed is the old one,
	# and this save would go over that Toon's jellybeans and tasks.
	var av_id := int(record.get("av_id", 0))
	if av_id <= 0:
		av_id = int(_avatars.get(sender, 0))
	if av_id <= 0:
		return
	_avatars[sender] = av_id
	_BOOSTS.hear(av_id, record.get("boosts"))
	var kept := _BANK.recall(av_id)
	var merged := _BANK.prefer_laff(_BANK.merge_exp(av_id, record), kept)
	_BANK.store(av_id, merged)


@rpc("authority", "reliable")
func _claim_result(record: Dictionary) -> void:
	if is_authority():
		return
	var sent: Dictionary = _claims_sent.pop_front() if not _claims_sent.is_empty() else {}
	# Another Toon may have been picked since. This answer is not theirs.
	if int(record.get("av_id", 0)) > 0 and int(record["av_id"]) != ToonRoster.avatar_id():
		return
	var kept := int(sent.get("av_id", 0)) == ToonRoster.avatar_id() and _BANK.keep_newer(record, sent, _BANK.capture())
	_BANK.apply(record)
	if kept:
		keep_toon()


@rpc("any_peer", "reliable")
func _request_board(district: int, slug: String, block: int, toon_name: String, hp: int, max_hp: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_open_board(district, slug, block, sender, toon_name, hp, max_hp)


@rpc("any_peer", "reliable")
func _request_hop(district: int, slug: String, block: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_open_hop(district, slug, block, sender)


@rpc("any_peer", "reliable")
func _request_next(district: int, slug: String, block: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_open_next(district, slug, block, sender)


@rpc("any_peer", "reliable")
func _request_floor_hop(district: int, slug: String, block: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_open_floor_hop(district, slug, block, sender)


@rpc("any_peer", "reliable")
func _request_fight(district: int, slug: String, cog_id: int, toon_name: String, hp: int, max_hp: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_open_fight(district, slug, cog_id, sender, toon_name, hp, max_hp)


@rpc("any_peer", "reliable")
func _request_factory(district: int, cog_id: int, x: float, y: float, z: float, yaw: float, toon_name: String, hp: int, max_hp: int) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		district = int(_peers[sender])
	_open_factory(district, cog_id, Vector3(x, y, z), yaw, sender, toon_name, hp, max_hp)


@rpc("any_peer", "reliable")
func _request_boarding_act(action: String, payload: Dictionary) -> void:
	if not is_authority():
		return
	_boarding_act(multiplayer.get_remote_sender_id(), action, payload)


@rpc("any_peer", "reliable")
func _request_facility_act(action: String, payload: Dictionary) -> void:
	if not is_authority():
		return
	_facility_act(multiplayer.get_remote_sender_id(), action, payload)


@rpc("any_peer", "reliable")
func _request_factory_act(action: String, payload: Dictionary) -> void:
	if not is_authority():
		return
	_factory_act(multiplayer.get_remote_sender_id(), action, payload)


@rpc("any_peer", "reliable")
func _request_factory_switch(trip: int, kind: int, ent_id: int, on: bool) -> void:
	if not is_authority():
		return
	var sender := multiplayer.get_remote_sender_id()
	_keep_factory_switch(sender, trip, kind, ent_id, on)
	_factory_switch.rpc(trip, kind, ent_id, on)


@rpc("authority", "reliable")
func _factory_switch(trip: int, kind: int, ent_id: int, on: bool) -> void:
	_apply_factory_switch(trip, kind, ent_id, on)


@rpc("any_peer", "reliable")
func _choose_gag(fight_id: int, track: int, level: int, target: int, the_exp: int, locked := true) -> void:
	if not is_authority():
		return
	_choose_fight(fight_id, multiplayer.get_remote_sender_id(), track, level, target, the_exp, locked)


@rpc("any_peer", "reliable")
func _request_cfo_begin() -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "cfo_begin")


@rpc("any_peer", "unreliable_ordered")
func _request_cfo_field(state: Dictionary) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "cfo_field", [multiplayer.get_remote_sender_id(), state])


@rpc("any_peer", "unreliable_ordered")
func _request_cfo_crane(state: Dictionary) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "cfo_crane", [multiplayer.get_remote_sender_id(), state])


@rpc("any_peer", "unreliable_ordered")
func _request_ceo_field(state: Dictionary) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "ceo_field", [multiplayer.get_remote_sender_id(), state])


@rpc("any_peer", "reliable")
func _request_ceo_serve(index: int) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "ceo_serve", [index])


@rpc("any_peer", "unreliable_ordered")
func _request_ceo_seat(state: Dictionary) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "ceo_seat", [multiplayer.get_remote_sender_id(), state])


@rpc("any_peer", "reliable")
func _request_ceo_begin(tables: int, flat_for: int) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "ceo_begin", [tables, flat_for])


@rpc("any_peer", "reliable")
func _request_ceo_hit(serial: int, kind: String, amount: int) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "ceo_hit", [serial, kind, amount])


@rpc("any_peer", "reliable")
func _request_cj_begin(hp: int, maximum: int) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "cj_begin", [hp, maximum])


@rpc("any_peer", "reliable")
func _request_cj_hit(serial: int, kind: String, amount: int) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "cj_hit", [serial, kind, amount])


@rpc("any_peer", "unreliable_ordered")
func _request_cj_field(state: Dictionary) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "cj_field", [multiplayer.get_remote_sender_id(), state])


@rpc("any_peer", "unreliable_ordered")
func _request_cj_shots(state: Dictionary) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "cj_shots", [multiplayer.get_remote_sender_id(), state])


@rpc("any_peer", "reliable")
func _request_cj_toonup(target: int, amount: int) -> void:
	if not is_authority():
		return
	_grant_cj_heal(target, amount)


@rpc("any_peer", "reliable")
func _request_cfo_hit(serial: int, kind: String, impact: float, scale: float) -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "cfo_hit", [serial, kind, impact, scale])


@rpc("any_peer", "reliable")
func _request_vp_begin() -> void:
	if not is_authority():
		return
	_boss_act(multiplayer.get_remote_sender_id(), "vp_begin")


@rpc("any_peer", "reliable")
func _request_vp_hit(kind: String) -> void:
	if not is_authority():
		return
	_accept_vp_hit(multiplayer.get_remote_sender_id(), kind)


@rpc("any_peer", "reliable")
func _request_vp_throw(x: float, y: float, z: float, fx: float, fy: float, fz: float, ux: float, uy: float, uz: float, power: float) -> void:
	if not is_authority():
		return
	_accept_vp_throw(multiplayer.get_remote_sender_id(), x, y, z, fx, fy, fz, ux, uy, uz, power)


@rpc("any_peer", "reliable")
func _request_heal(target: int) -> void:
	if not is_authority():
		return
	if multiplayer.get_remote_sender_id() == target:
		return
	_grant_heal(target)


@rpc("authority", "reliable")
func _apply_heal(max_hp: int, seq: int, gained: int) -> void:
	if is_authority():
		return
	_take_heal(max_hp, seq, gained)


@rpc("any_peer", "reliable")
func _request_laff(hp: int, max_hp: int) -> void:
	if not is_authority():
		return
	_apply_battle_laff(multiplayer.get_remote_sender_id(), hp, max_hp)


@rpc("any_peer", "reliable")
func _request_gain(amount: int, hp: int, max_hp: int) -> void:
	if is_authority():
		_apply_gain(multiplayer.get_remote_sender_id(), amount, hp, max_hp)


@rpc("any_peer", "reliable")
func _reward_done(fight_id: int) -> void:
	if not is_authority():
		return
	_close_reward(fight_id, multiplayer.get_remote_sender_id())


func _close_reward(fight_id: int, peer: int) -> void:
	var fights := get_node_or_null("/root/StreetTraffic/StreetFights")
	if fights != null and fights.has_method("reward_done"):
		fights.call("reward_done", fight_id, peer)


## Who saved a building, for the plaques in its shop. Only the Toon who walked in is told.
static func ask_rescue(slug: String, block: int) -> void:
	var net := live()
	if net == null:
		return
	if is_authority():
		net._tell_rescue(peer_id(), district_id(), slug, block)
	elif net._role == "client":
		net._request_rescue.rpc_id(1, slug, block)


@rpc("any_peer", "reliable")
func _request_rescue(slug: String, block: int) -> void:
	if is_authority():
		var sender := multiplayer.get_remote_sender_id()
		if _peers.has(sender):
			_tell_rescue(sender, int(_peers[sender]), slug, block)


func _tell_rescue(peer: int, district: int, slug: String, block: int) -> void:
	var platoon: GDScript = load("res://scenes/streets/toon_platoon.gd")
	var channel: String = platoon.rescue_channel(district, slug, block)
	var state := {"rows": platoon.rescuers(district, slug, block)}
	if peer == peer_id():
		_states[channel] = _pack(state)
		state_changed.emit(channel)
		if _role == "host":
			_states.erase(channel)
	else:
		_receive_state.rpc_id(peer, channel, state)


@rpc("any_peer", "reliable")
func _request_street(district: int, slug: String) -> void:
	if is_authority():
		var sender := multiplayer.get_remote_sender_id()
		_request_suits(district, slug, sender)


func _pack(value: Variant) -> Variant:
	if value is Vector3:
		var point := value as Vector3
		return [point.x, point.y, point.z]
	if value is Dictionary:
		var copy := {}
		var source: Dictionary = value
		for key in source:
			var item: Variant = source[key]
			copy[key] = item if typeof(item) <= TYPE_STRING else _pack(item)
		return copy
	if value is Array:
		var copy: Array = []
		for item in value as Array:
			copy.append(item if typeof(item) <= TYPE_STRING else _pack(item))
		return copy
	return value
