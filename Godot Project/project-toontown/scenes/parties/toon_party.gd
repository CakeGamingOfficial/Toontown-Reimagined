extends Node3D

## PartyPlanner and the activities a party actually pays out.
## Parties are PartyHood, zone 18000. PartyLoader loads phase_13/dna/party_sz.dna
## and shifts the safe zone 10 units west. Activities sit on that grid.
## The clock is the 100 jellybean base. Each activity adds its original cost.
## A party lasts PARTY_DURATION, 30 minutes. Cannon, trampoline, catch, tug,
## and cog pies pay the original jellybean amounts.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _PANEL := preload("res://scenes/estate/garden_panel.gd")
const _LOADING := preload("res://scenes/gui/loading_screen.gd")
const _FILE := "user://toon_party.json"
const _GROUNDS := "res://scenes/playgrounds/party_grounds.tscn"
const _LENGTH := 1800.0
const _HOME := "res://scenes/playgrounds/toontown_central.tscn"
const _BASE := 100
const _CELL_X := 14.4
const _CELL_Y := 14.6
const _GEOM_SHIFT_X := -10.0

const _MODELS := {
	"clock": "res://assets/parties/clock.glb",
	"cannon": "res://assets/parties/cannon.glb",
	"trampoline": "res://assets/parties/trampoline.glb",
	"jukebox": "res://assets/parties/jukebox.glb",
	"dance": "res://assets/parties/dance.glb",
	"tug": "res://assets/parties/tug.glb",
	"fireworks": "res://assets/parties/fireworks.glb",
	"catch": "res://assets/parties/catch.glb",
	"cog": "res://assets/parties/cog.glb",
}

# Grid squares are the activity's center cell. Even footprints use
# PartyUtils.getCenterPosFromGridSize and shift half a cell.
const _LAYOUT := {
	"clock": {"at": Vector2i(9, 7), "size": Vector2i(1, 1), "reach": 6.0},
	"cannon": {"at": Vector2i(11, 7), "size": Vector2i(1, 1), "reach": 8.0},
	"jukebox": {"at": Vector2i(7, 7), "size": Vector2i(1, 1), "reach": 8.0},
	"trampoline": {"at": Vector2i(9, 4), "size": Vector2i(2, 2), "reach": 14.0},
	"dance": {"at": Vector2i(9, 11), "size": Vector2i(3, 3), "reach": 18.0},
	"tug": {"at": Vector2i(4, 3), "size": Vector2i(4, 4), "reach": 20.0},
	"fireworks": {"at": Vector2i(13, 3), "size": Vector2i(4, 2), "reach": 16.0},
	"catch": {"at": Vector2i(3, 7), "size": Vector2i(5, 5), "reach": 24.0},
	"cog": {"at": Vector2i(14, 7), "size": Vector2i(5, 5), "reach": 24.0},
}

const _ACTIVITIES := [
	{"id": "cannon", "name": "Cannon", "cost": 50},
	{"id": "trampoline", "name": "Jellybean Trampoline", "cost": 50, "rules": "Bounce as high as you can and collect the jellybeans!"},
	{"id": "jukebox", "name": "Jukebox", "cost": 50},
	{"id": "dance", "name": "Dance Floor", "cost": 100},
	{"id": "tug", "name": "Tug-of-War", "cost": 200, "rules": "Tap left and right, one after the other. Match the target speed to pull the other Toon into the water!"},
	{"id": "fireworks", "name": "Fireworks", "cost": 200, "rules": "Start the fireworks show? You can only do this once."},
	{"id": "catch", "name": "Party Catch", "cost": 300, "rules": "Catch whatever falls out of the trees. Every catch is worth a jellybean. Dodge the anvils!"},
	{"id": "cog", "name": "Cog-O-War", "cost": 300, "rules": "Throw pies to push the Cogs across the arena before time runs out!"},
]

static var _party: Dictionary = {}
static var _visit: Dictionary = {}
static var _loaded := false

const _CANNON := preload("res://scenes/parties/party_cannon.gd")
const _TRAMP := preload("res://scenes/parties/party_trampoline.gd")
const _CATCH := preload("res://scenes/parties/party_catch.gd")
const _TUG := preload("res://scenes/parties/party_tug.gd")
const _COG := preload("res://scenes/parties/party_cog.gd")
const _JUKEBOX := preload("res://scenes/parties/party_jukebox.gd")
const _DANCE := preload("res://scenes/parties/party_dance.gd")
const _BOARD := preload("res://scenes/parties/party_board.gd")

const _STATION_OF := {
	0: "jukebox",
	1: "cannon",
	2: "trampoline",
	3: "catch",
	4: "dance",
	5: "tug",
	6: "fireworks",
	7: "clock",
	8: "jukebox",
	9: "dance",
	10: "cog",
	11: "trampoline",
	12: "catch",
	13: "trampoline",
	14: "cog",
	15: "dance",
	16: "dance",
	17: "jukebox",
	18: "jukebox",
	19: "trampoline",
}
const _ACT_MODEL := {
	11: "res://assets/parties/trampoline_victory.glb",
	12: "res://assets/parties/catch_winter.glb",
	13: "res://assets/parties/trampoline_winter.glb",
	14: "res://assets/parties/cog_winter.glb",
	15: "res://assets/parties/dance_valentine.glb",
	16: "res://assets/parties/dance_valentine_20.glb",
	17: "res://assets/parties/jukebox_valentine.glb",
	18: "res://assets/parties/jukebox_valentine_40.glb",
	19: "res://assets/parties/trampoline_valentine.glb",
}
const _DECOR_MODEL := {
	0: "res://assets/parties/decor/balloon_anvil.glb",
	1: "res://assets/parties/decor/balloon_stage.glb",
	2: "res://assets/parties/decor/bow.glb",
	3: "res://assets/parties/decor/cake.glb",
	4: "res://assets/parties/decor/castle.glb",
	5: "res://assets/parties/decor/gift_pile.glb",
	6: "res://assets/parties/decor/horn.glb",
	7: "res://assets/parties/decor/mardi_gras.glb",
	8: "res://assets/parties/decor/noise_makers.glb",
	9: "res://assets/parties/decor/pinwheel.glb",
	10: "res://assets/parties/decor/gag_globe.glb",
	11: "res://assets/parties/decor/bean_banner.glb",
	12: "res://assets/parties/decor/gag_cake.glb",
	13: "res://assets/parties/decor/heart_target.glb",
	14: "res://assets/parties/decor/heart_banner.glb",
	15: "res://assets/parties/decor/flying_heart.glb",
	16: "res://assets/parties/decor/hydra.glb",
	17: "res://assets/parties/decor/banner_victory.glb",
	18: "res://assets/parties/decor/cannon_victory.glb",
	19: "res://assets/parties/decor/cog_statue_victory.glb",
	20: "res://assets/parties/decor/tube_cog.glb",
	21: "res://assets/parties/decor/cog_ice_cream_victory.glb",
	22: "res://assets/parties/decor/cog_ice_cream_winter.glb",
	23: "res://assets/parties/decor/stage_winter.glb",
	24: "res://assets/parties/decor/cog_statue_winter.glb",
	25: "res://assets/parties/decor/snowman.glb",
	26: "res://assets/parties/decor/snow_doodle.glb",
	27: "res://assets/parties/decor/balloon_anvil_valentine.glb",
}
const _DECOR: PackedStringArray = [
	"Balloon Anvil", "Party Stage", "Party Bow", "Cake", "Party Castle",
	"Gift Pile", "Streamer Horn", "Party Gate", "Noise Makers", "Pinwheel",
	"Gag Globe", "Bean Banner", "Gag Cake", "Cupid's Heart", "Candy Hearts Banner",
	"Flying Heart", "Victory Bandstand", "Victory Banner", "Confetti Cannons",
	"Cog & Doodle", "Cog Flappy Man", "Cog Ice Cream", "CogCicle", "Holiday Bandstand",
	"Chilly Cog", "Snowman", "SnowDoodle", "ValenToons Anvil",
]

var gate := false
var _public_pick := ""
var _layer: CanvasLayer
var _panel: Control
var _spots: Array[Node3D] = []
var _skip: Node3D
var _clocks: Array[Label3D] = []
var _clock_wait := 0.0
var _warned := 99999.0
var _ended := false
var _board: Node
var _busy := false
var _gate := false
var _play: Node
var _wait_out := false


static func place_gate(host: Node) -> void:
	if host.get_node_or_null("PartyGate") != null:
		return
	var the_gate := _find_gate(host)
	if the_gate == null:
		return
	var here := load("res://scenes/parties/toon_party.gd").new() as Node3D
	here.name = "PartyGate"
	here.set("gate", true)
	host.add_child(here)
	here.global_position = the_gate.global_position


static func _find_gate(node: Node) -> Node3D:
	var the_name := String(node.name)
	if the_name.contains("partyGate") or the_name.begins_with("prop_party_gate"):
		return node as Node3D
	for child in node.get_children():
		var found := _find_gate(child)
		if found != null:
			return found
	return null


static func place_grounds(host: Node) -> void:
	if not active() and not visiting():
		return
	if host.get_node_or_null("PartyGrounds") != null:
		return
	var here: Node = load("res://scenes/parties/toon_party.gd").new()
	here.name = "PartyGrounds"
	host.add_child(here)


static func active() -> bool:
	_ensure()
	var now := Time.get_unix_time_from_system()
	return float(_party.get("until", 0.0)) > now and float(_party.get("start", 0.0)) <= now


## TTChatInputSpeedChat.addInsidePartiesMenu. The host line is first. Activity
## lines follow ids 0 through 6, then decorations, then the cake line.
static func inside_lines() -> PackedStringArray:
	if not active() and not visiting():
		return PackedStringArray()
	var lines := PackedStringArray()
	if hosting() and not visiting():
		lines.append("Welcome to my party!")
	lines.append("This party rules!")
	lines.append("Your party is fun!")
	lines.append("It's party time!")
	lines.append("Time is running out!")
	lines.append("No cogs allowed!")
	var acts := {}
	var decors := {}
	var layout := String(_visit.get("layout", "")) if visiting() else ""
	if layout == "":
		_ensure()
		layout = String(_party.get("layout", ""))
	if layout != "":
		for piece in layout.split(",", false):
			var bits := piece.split(":")
			if bits.size() < 2:
				continue
			if bits[0] == "a":
				acts[int(bits[1])] = true
			elif bits[0] == "d":
				decors[int(bits[1])] = true
	else:
		_ensure()
		var named := {"jukebox": 0, "cannon": 1, "trampoline": 2, "catch": 3, "dance": 4, "tug": 5, "fireworks": 6}
		for id in _party.get("activities", []):
			var key := String(id)
			if named.has(key):
				acts[int(named[key])] = true
	if acts.has(0):
		lines.append("I like this song!")
		lines.append("This music is great!")
	if acts.has(1):
		lines.append("Cannons are a blast!")
	if acts.has(2):
		lines.append("Watch me jump!")
		lines.append("Trampolines are fun!")
	if acts.has(3):
		lines.append("Let's play Catch!")
	if acts.has(4):
		lines.append("Let's dance!")
		lines.append("To the dance floor!")
	if acts.has(5):
		lines.append("Let's play Tug of War!")
	if acts.has(6):
		lines.append("Start the fireworks!")
		lines.append("These fireworks are beautiful!")
	if not decors.is_empty():
		lines.append("Nice decorations.")
		if decors.has(3):
			lines.append("I wish I could eat this cake!")
	return lines


static func hosting() -> bool:
	_ensure()
	return float(_party.get("until", 0.0)) > Time.get_unix_time_from_system()


static func visiting() -> bool:
	var now := Time.get_unix_time_from_system()
	return float(_visit.get("until", 0.0)) > now and float(_visit.get("start", 0.0)) <= now


static func begin_visit(state: Dictionary) -> void:
	_visit = {
		"until": float(state.get("until", 0.0)),
		"start": float(state.get("start", 0.0)),
		"layout": String(state.get("layout", "")),
		"host": String(state.get("name", "")),
		"cannon": 0,
		"catch": 0,
	}


## Two parties use the same grounds. This tells them apart, and the host and
## every guest work out the same one.
static func party_key() -> String:
	_ensure()
	var row := _visit if visiting() else _party
	return "%s-%d" % [String(row.get("host", "")).to_lower().replace(" ", ""), int(float(row.get("start", 0.0)))]


## A friend is at a party. Going to them means going to that party.
static func visit_key(key: String) -> bool:
	for channel in ToonNet.channels("party:"):
		var row := ToonNet.latest(channel)
		var found := "%s-%d" % [String(row.get("name", "")).to_lower().replace(" ", ""), int(float(row.get("start", 0.0)))]
		if found != key or not _welcome(row):
			continue
		if int(String(channel).trim_prefix("party:")) == ToonNet.peer_id():
			clear_visit()
		else:
			begin_visit(row)
		return true
	return false


## Anyone can come to a public party. A private one is for the guest list.
static func _welcome(row: Dictionary) -> bool:
	var now := Time.get_unix_time_from_system()
	if float(row.get("until", 0.0)) <= now or float(row.get("start", 0.0)) > now:
		return false
	return not bool(row.get("private", false)) or _invited(row)


static func _invited(row: Dictionary) -> bool:
	var guests: Variant = row.get("guests", [])
	return guests is Array and (guests as Array).has("av:%d" % ToonRoster.avatar_id())


static func clear_visit() -> void:
	_visit = {}


static func plan(ids: Array) -> String:
	_ensure()
	if hosting():
		return "You already have a party going."
	var cost := _BASE
	var chosen: Array = []
	var has_juke := false
	var has_dance := false
	for id in ids:
		var card := _card(String(id))
		if card.is_empty():
			continue
		if String(id) == "jukebox" and has_juke:
			continue
		if String(id) == "dance" and has_dance:
			continue
		has_juke = has_juke or String(id) == "jukebox"
		has_dance = has_dance or String(id) == "dance"
		cost += int(card.get("cost", 0))
		chosen.append(String(id))
	if cost < _BASE:
		return "A party costs at least %d jellybeans." % _BASE
	if not _BEANS.take_beans(cost, true):
		return "You need %d jellybeans." % cost
	var started := Time.get_unix_time_from_system()
	_party = {
		"until": started + _LENGTH,
		"start": started,
		"activities": chosen,
		"cannon": 0,
		"catch": 0,
	}
	_save()
	return "Your party has started. It lasts 30 minutes."


static func summary() -> String:
	_ensure()
	if not hosting():
		return "No party is planned. A party costs %d jellybeans plus activities." % _BASE
	var now := Time.get_unix_time_from_system()
	var start := float(_party.get("start", 0.0))
	var names := String(_party.get("summary", ""))
	if names == "":
		names = "Clock"
		for id in _party.get("activities", []):
			names += ", " + String(_card(String(id)).get("name", id))
	if start > now:
		var wait := int(start - now)
		return "Your party starts in %d:%02d.\nCome back to a party gate then!" % [wait / 60, wait % 60]
	var left := int(float(_party.get("until", 0.0)) - now)
	return "Party time left: %d:%02d\n%s" % [left / 60, left % 60, names]


func _ready() -> void:
	_gate = gate
	_layer = CanvasLayer.new()
	_layer.layer = 25
	_layer.visible = false
	add_child(_layer)
	_panel = _PANEL.new()
	_layer.add_child(_panel)
	if not _gate:
		_stations()
		_board = _BOARD.board()
		if _board != null:
			_board.connect("changed", _board_changed)
			_board.call("enter", party_key())
		for marker in _spots:
			if String(marker.get_meta("act")) == "jukebox" and get_node_or_null("PartyJukebox") == null:
				var juke := _JUKEBOX.new() as Node
				juke.name = "PartyJukebox"
				add_child(juke)
				juke.connect("closed", _release)
				juke.call("plug_in", _spot_name(marker), int(marker.get_meta("act_id", 0)))
		# A server that restarted has forgotten the party.
		if not visiting():
			_announce()


func _exit_tree() -> void:
	if _board != null and is_instance_valid(_board):
		_board.call("leave")


## What the party board calls this activity.
func _spot_name(marker: Node3D) -> String:
	return "%s:%s" % [String(marker.get_meta("act")), String(marker.name)]


## Other toons' cannons turn, and the fireworks go up, for everyone here.
func _board_changed(spot: String) -> void:
	var state: Dictionary = _board.call("seen", spot)
	if spot.begins_with("cannon:"):
		var marker := get_node_or_null(spot.get_slice(":", 1)) as Node3D
		if marker == null or int(state.get("holder", 0)) == ToonNet.peer_id():
			return
		var taken := int(state.get("holder", 0)) != 0
		marker.rotation_degrees.y = float(state.get("yaw", 0.0)) if taken else 0.0
		for found in marker.find_children("cannon*", "MeshInstance3D", true, false):
			(found as Node3D).rotation_degrees = Vector3(float(state.get("pitch", 45.0)) if taken else 45.0, 0.0, 0.0)
	elif spot.begins_with("fireworks:") and state.has("at"):
		var host := get_parent()
		if host != null and host.has_method("show_fireworks") and host.get_node_or_null("FireworkShow") == null:
			host.call("show_fireworks", "summer", int(state["at"]), float(state.get("delay", 5)))


func _process(delta: float) -> void:
	if _gate:
		_watch_start(delta)
	else:
		_watch_clock(delta)
	if _busy:
		return
	var body := _body()
	if body == null:
		return
	if _gate:
		if _beside_party_person(body):
			return
		var near := global_position.distance_to(body.global_position) <= 4.0
		if not near:
			_wait_out = false
			return
		if _wait_out:
			return
		_busy = true
		_open_planner()
		return
	if _toon_busy():
		return
	# Whatever was just finished stays quiet until the toon walks away from it.
	if _skip != null and not _touching(_skip, body.global_position, 2.0):
		_skip = null
	for marker in _spots:
		if marker == _skip or not _touching(marker, body.global_position, 0.0):
			continue
		_busy = true
		_skip = marker
		_open_activity(String(marker.get_meta("act")), marker)
		return


## Each activity starts where its model says to go in.
func _touching(marker: Node3D, at: Vector3, extra: float) -> bool:
	var gap := at - marker.global_position
	if absf(gap.y) > 12.0:
		return false
	var flat := Vector2(gap.x, gap.z)
	match String(marker.get_meta("act")):
		"cannon":
			return flat.length() < 4.2 + extra
		"trampoline":
			return flat.length() < 7.6 + extra
		"jukebox":
			return flat.length() < 4.5 + extra
		"dance":
			return flat.length() < 20.0 + extra
		"tug":
			return flat.length() < 25.0 + extra
		"catch":
			return absf(flat.x) < 23.0 + extra and absf(flat.y) < 23.0 + extra
		"cog":
			# The arrows on the ground in front of the two doors.
			return absf(absf(flat.x) - 20.6) < 4.5 + extra and flat.y > 19.0 - extra and flat.y < 29.0 + extra
		"fireworks":
			return flat.length() < 19.0 + extra
	return false


func _toon_busy() -> bool:
	var toon := get_parent().get_node_or_null("PlaygroundToon")
	return toon != null and toon.has_method("is_held") and bool(toon.call("is_held"))


## The gate tells the host when the party they planned has begun.
func _watch_start(delta: float) -> void:
	_clock_wait -= delta
	if _clock_wait > 0.0:
		return
	_clock_wait = 1.0
	_ensure()
	if bool(_party.get("told", false)) or not active():
		return
	_party["told"] = true
	_save()
	_say_alert("Your party has started! Walk to a party gate to go there.")


func _watch_clock(delta: float) -> void:
	_clock_wait -= delta
	if _clock_wait > 0.0 or _ended:
		return
	_clock_wait = 0.25
	var left := float(_bean_book().get("until", 0.0)) - Time.get_unix_time_from_system()
	var whole := maxi(int(ceil(left)), 0)
	for face in _clocks:
		face.text = "%d:%02d" % [whole / 60, whole % 60]
	for mark: float in [300.0, 60.0]:
		if left <= mark and _warned > mark and left > mark - 30.0:
			_say_alert("The party ends in %s!" % ("5 minutes" if mark > 100.0 else "1 minute"))
	_warned = minf(_warned, left)
	if left <= 0.0:
		_end_party()


func _end_party() -> void:
	_ended = true
	_busy = true
	var juke := get_node_or_null("PartyJukebox")
	if _play != null and is_instance_valid(_play) and _play != juke:
		_play.queue_free()
	elif juke != null:
		juke.call("_leave_gui")
	_play = null
	_hold(true)
	_panel.call("wipe")
	_panel.call("say", "The party is over!", "Thanks for coming! It's time to go back to the playground.")
	_layer.visible = true
	_add("OK", _go_home)
	get_tree().create_timer(10.0).timeout.connect(_go_home)


func _go_home() -> void:
	if not is_inside_tree() or bool(get_meta("gone_home", false)):
		return
	set_meta("gone_home", true)
	clear_visit()
	_layer.visible = false
	_hold(false)
	load("res://scenes/playgrounds/playground_toon.gd").teleport_in = true
	_LOADING.change_to(_HOME)


func _say_alert(text: String) -> void:
	for node in get_tree().root.find_children("*", "SpeedChat", true, false):
		if node.has_method("alert"):
			node.call("alert", text)
			return


func _open_planner() -> void:
	_hold(true)
	_announce()
	_paint_gate()


func _paint_gate() -> void:
	_public_pick = ""
	_clear()
	_layer.visible = true
	if active():
		_say("Your Party", summary())
		_add("Go to My Party", _go)
	elif hosting():
		_say("Your Party", summary())
	else:
		_say("Toontown Party Planner", "Hosting your own party is a lot of fun!")
		_add("Plan a Party", _open_editor)
	_add("Find a Party", _paint_public)
	_add("Close", _close)


func _say(title: String, text: String) -> void:
	_panel.call("say", title, text)


func _open_editor() -> void:
	if hosting():
		_say("Toontown Party Planner", "You can only host one party at a time, sorry.")
		return
	open_planner()


func open_planner() -> void:
	_hold(true)
	_layer.visible = false
	if get_node_or_null("PartyPlanner") != null:
		return
	var planner := load("res://scenes/parties/party_planner.gd").new() as Node
	planner.name = "PartyPlanner"
	add_child(planner)


func _beside_party_person(body: Node3D) -> bool:
	var host := get_parent()
	if host == null:
		return false
	for node: Node in get_tree().get_nodes_in_group("party_person"):
		var person := node as Node3D
		if person == null or not host.is_ancestor_of(person):
			continue
		if person.global_position.distance_to(body.global_position) <= 2.4:
			return true
	return false


func _paint_public() -> void:
	_clear()
	_layer.visible = true
	var now := Time.get_unix_time_from_system()
	var shown := 0
	for channel in ToonNet.channels("party:"):
		var row := ToonNet.latest(channel)
		if not _welcome(row) or int(String(channel).trim_prefix("party:")) == ToonNet.peer_id():
			continue
		shown += 1
		if shown > 6:
			break
		_add("%s (%d min)" % [String(row.get("name", "A Toon")), int((float(row["until"]) - now) / 60.0)], _choose_public.bind(channel))
	if shown == 0:
		_say("Find a Party", "Nobody is having a party you can go to right now.")
	else:
		_say("Find a Party", "Whose party would you like to go to?")
	_add("Back", _paint_gate)


func _choose_public(channel: String) -> void:
	_public_pick = channel
	var row := ToonNet.latest(channel)
	_clear()
	var line := String(row.get("activities", ""))
	_say("%s's Party" % String(row.get("name", "A Toon")), ("You're invited!\n" if bool(row.get("private", false)) else "") + (line if line != "" else "A Party Clock"))
	_add("Go to Party", _join_public)
	_add("Back", _paint_public)


func _join_public() -> void:
	var row := ToonNet.latest(_public_pick)
	if not _welcome(row):
		_clear()
		_say("Find a Party", "Sorry. That party is no longer available.")
		_add("Back", _paint_public)
		return
	begin_visit(row)
	_travel()


func _go() -> void:
	clear_visit()
	_travel()


func _travel() -> void:
	_layer.visible = false
	_hold(false)
	_busy = true
	var arrival = load("res://scenes/playgrounds/playground_toon.gd")
	arrival.teleport_in = true
	_LOADING.change_to(_GROUNDS)


func _stations() -> void:
	if visiting():
		_place_layout(String(_visit.get("layout", "")))
		return
	_ensure()
	var layout := String(_party.get("layout", ""))
	if layout != "":
		_place_layout(layout)
		return
	_spot("clock")
	for id in _party.get("activities", []):
		_spot(String(id))


func _place_layout(layout: String) -> void:
	for piece in layout.split(",", false):
		var bits := piece.split(":")
		if bits.size() < 6:
			continue
		var at := Vector2i(int(bits[2]), 14 - int(bits[3]))
		var size := Vector2i(int(bits[4]), int(bits[5]))
		_spot_at(String(bits[0]), int(bits[1]), at, size)


func _spot(id: String) -> void:
	var layout: Dictionary = _LAYOUT.get(id, {})
	if layout.is_empty():
		return
	var marker := Node3D.new()
	marker.name = id
	marker.position = _grid(layout["at"] as Vector2i, layout["size"] as Vector2i)
	marker.set_meta("act", id)
	if not _card(id).is_empty():
		_spots.append(marker)
	if id == "jukebox":
		marker.set_meta("act_id", 0)
	elif id == "dance":
		marker.set_meta("act_id", 4)
	elif id == "fireworks":
		marker.set_meta("act_id", 6)
	add_child(marker)
	var packed = load(String(_MODELS.get(id, "")))
	if packed is PackedScene:
		var placed := (packed as PackedScene).instantiate()
		marker.add_child(placed)
		_make_solid(placed)
		preload("res://scenes/liquids/liquids.gd").dress(placed)
	if id == "clock":
		_add_clock(marker)


func _spot_at(kind: String, id: int, at: Vector2i, size: Vector2i) -> void:
	var station := ""
	if kind == "a":
		station = String(_STATION_OF.get(id, ""))
	var marker := Node3D.new()
	marker.name = "spot_%d_%d_%d" % [id, at.x, at.y]
	marker.position = _grid(at, size)
	if station != "" and station != "clock":
		marker.set_meta("act", station)
		_spots.append(marker)
	marker.set_meta("act_id", id)
	add_child(marker)
	var model_path := ""
	if kind == "a":
		model_path = String(_ACT_MODEL.get(id, ""))
		if model_path == "" and station != "" and _MODELS.has(station):
			model_path = String(_MODELS[station])
	elif kind == "d":
		model_path = String(_DECOR_MODEL.get(id, ""))
	if model_path != "":
		var packed = load(model_path)
		if packed is PackedScene:
			var placed := (packed as PackedScene).instantiate()
			marker.add_child(placed)
			_make_solid(placed)
			if station == "clock":
				_add_clock(marker)
			if kind == "d":
				preload("res://scenes/parties/party_decor.gd").dress(placed, id)
			return
	if kind != "d" or id < 0 or id >= _DECOR.size():
		return
	var label := Label3D.new()
	label.text = String(_DECOR[id])
	label.font_size = 64
	label.pixel_size = 0.02
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.outline_size = 12
	label.modulate = Color(1, 0.9, 0.95)
	label.position = Vector3(0, 2.2, 0)
	marker.add_child(label)


## The model files have no collision. Everything but the flat cards, leaves,
## flags, and shadows stops a toon.
func _make_solid(model: Node) -> void:
	for found in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := found as MeshInstance3D
		var words := ""
		var current: Node = mesh
		while current != null and current != model:
			words += String(current.name).to_lower() + " "
			current = current.get_parent()
		var soft := false
		for word: String in ["shadow", "billboard", "leaf", "leaves", "flag", "banner", "fence", "arrow", "water", "ground", "balloon", "flat", "discoball", "wing", "torch"]:
			if words.contains(word):
				soft = true
				break
		if soft or mesh.mesh == null or mesh.get_aabb().size.length() < 0.5:
			continue
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var solid := mesh.mesh.create_trimesh_shape()
		if solid == null:
			body.free()
			continue
		solid.backface_collision = true
		shape.shape = solid
		body.add_child(shape)
		mesh.add_child(body)


## The blank sign under the dial counts down.
func _add_clock(marker: Node3D) -> void:
	for side in 2:
		var face := Label3D.new()
		face.font = _GUI.sign_font()
		face.font_size = 96
		face.pixel_size = 0.0125
		face.modulate = Color(0.75, 0.1, 0.1)
		face.outline_modulate = Color(1, 1, 1)
		face.outline_size = 10
		face.position = Vector3(0.0, 6.2, 1.35 if side == 0 else -1.35)
		face.rotation_degrees.y = 0.0 if side == 0 else 180.0
		marker.add_child(face)
		_clocks.append(face)


func _grid(at: Vector2i, size: Vector2i) -> Vector3:
	# PartyUtils.convertDistanceFromPartyGrid, then PartyLoader's -10 shift.
	var px := float(at.x) * _CELL_X - _CELL_X * 18.0 / 2.0 + _CELL_X / 2.0
	var py := float(at.y) * _CELL_Y - _CELL_Y * 15.0 / 2.0 + _CELL_Y / 2.0
	if size.x % 2 == 0:
		px += _CELL_X / 2.0
	if size.y % 2 == 0:
		py += _CELL_Y / 2.0
	return Vector3(px + _GEOM_SHIFT_X, 0.0, -py)


func holds_camera() -> bool:
	return _play != null and is_instance_valid(_play) and _play.has_method("holds_camera") and bool(_play.call("holds_camera"))


func aim(camera: Camera3D) -> void:
	if holds_camera():
		_play.call("aim", camera)


func _open_activity(id: String, marker: Node3D) -> void:
	_hold(true)
	var card := _card(id)
	var rules := String(card.get("rules", ""))
	if id == "fireworks" and visiting():
		_show_note("Only the host can start the fireworks.", String(card["name"]))
		return
	if rules == "":
		_begin(id, marker)
		return
	_clear()
	var here: Dictionary = _board.call("seen", _spot_name(marker)) if _board != null else {}
	var crowd := (here.get("who", {}) as Dictionary).size()
	if crowd > 0 and String(here.get("phase", "")) == "wait":
		rules += "\n%s waiting for you!" % ("1 Toon is" if crowd == 1 else "%d Toons are" % crowd)
	elif crowd > 0 and String(here.get("phase", "")) == "play" and id == "catch":
		rules += "\nA round is going. Jump in!"
	_say(String(card["name"]), rules)
	_layer.visible = true
	if id == "tug":
		_add("Left Side", _begin.bind(id, marker, 0))
		_add("Right Side", _begin.bind(id, marker, 1))
	else:
		# The blue door of the Cog arena is on the +x side.
		var team := 0
		var body := _body()
		if id == "cog" and body != null and body.global_position.x < marker.global_position.x:
			team = 1
		_add("Start" if id == "fireworks" else "Play", _begin.bind(id, marker, team))
	_add("Not Now", _close)


func _begin(id: String, marker: Node3D, team: int = 0) -> void:
	_layer.visible = false
	var body := _body() as CharacterBody3D
	if body == null or marker == null:
		_close()
		return
	var origin := marker.global_position
	var book := _bean_book()
	if id == "fireworks":
		_launch_fireworks(origin, book)
		return
	if id == "jukebox":
		var playing := get_node_or_null("PartyJukebox")
		if playing == null:
			_close()
			return
		_play = playing
		playing.call("open_gui")
		return
	var scripts := {"cannon": _CANNON, "trampoline": _TRAMP, "catch": _CATCH, "tug": _TUG, "cog": _COG, "dance": _DANCE}
	var play := (scripts[id] as GDScript).new() as Node
	play.name = "PartyPlay"
	play.set_meta("act_id", int(marker.get_meta("act_id", 0)))
	play.set_meta("marker", marker)
	play.set_meta("spot", _spot_name(marker))
	play.set_meta("team", team)
	add_child(play)
	_play = play
	if play.has_signal("finished"):
		play.finished.connect(_played)
	play.call("setup", body, origin, book)


func _played(base_beans: int, message: String) -> void:
	_play = null
	if not visiting():
		_save()
	var paid := _pay(base_beans)
	if message == "":
		_close()
		return
	if message.contains("%d"):
		message = message % paid
	_show_note(message, "Party Time!")


func _show_note(message: String, title: String = "Party Time!") -> void:
	_clear()
	_say(title, message)
	_layer.visible = true
	_add("OK", _close)


func _pay(gain: int) -> int:
	var paid := gain * int(_HOLIDAYS.bean_scale("party"))
	if paid > 0:
		_BEANS.add_beans(paid)
	return paid


func _launch_fireworks(_origin: Vector3, book: Dictionary) -> void:
	if visiting():
		_show_note("Only the host can start this activity. Sorry.")
		return
	if bool(book.get("fireworks_done", false)):
		_show_note("The fireworks show is over.")
		return
	var host := get_parent()
	if host != null and host.get_node_or_null("FireworkShow") != null:
		_show_note("The fireworks show has already started.")
		return
	book["fireworks_done"] = true
	if not visiting():
		_save()
	# Only this party sees them. The whole server used to.
	if _board != null:
		for marker in _spots:
			if String(marker.get_meta("act")) == "fireworks":
				_board.call("tell", _spot_name(marker), "fire")
				break
	_release()


func _release() -> void:
	_play = null
	_layer.visible = false
	_hold(false)
	_busy = false
	_wait_out = true


func _close() -> void:
	_layer.visible = false
	_hold(false)
	_busy = false
	_wait_out = true


func _add(caption: String, the_call: Callable) -> void:
	_panel.call("choice", caption, the_call)


func _clear() -> void:
	_panel.call("wipe")


func _body() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as Node3D


func _hold(holding: bool) -> void:
	var host := get_parent()
	if host == null:
		return
	var toon := host.get_node_or_null("PlaygroundToon")
	if toon != null and toon.has_method("hold_for_race"):
		toon.call("hold_for_race", holding)


func commit_party(items: Array, guests: Array, is_public: bool, when_unix: float, theme: String) -> String:
	_ensure()
	if hosting():
		return "Sorry, you are already hosting a party.\nIf you want to plan another party, please\ncancel your current party."
	var cost := 0
	var layout := ""
	var activities: Array = []
	var seen := {}
	var summary_text := ""
	var seen_name := {}
	var guest_ids: Array = []
	var guest_names: Array = []
	for item in items:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = item
		var kind := String(row.get("kind", "a"))
		var id := int(row.get("id", 0))
		var piece := "%s:%d:%d:%d:%d:%d" % [kind, id, int(row.get("x", 0)), int(row.get("y", 0)), int(row.get("w", 1)), int(row.get("h", 1))]
		if layout != "":
			layout += ","
		layout += piece
		cost += int(row.get("cost", 0))
		var station := String(row.get("station", ""))
		if station != "" and station != "clock" and not bool(seen.get(station, false)):
			seen[station] = true
			activities.append(station)
		var invite := String(row.get("invite", ""))
		if kind == "a" and invite != "" and not bool(seen_name.get(invite, false)):
			seen_name[invite] = true
			if summary_text != "":
				summary_text += ", "
			summary_text += invite
	for guest in guests:
		if typeof(guest) != TYPE_DICTIONARY:
			continue
		var who: Dictionary = guest
		guest_ids.append(String(who.get("id", "")))
		guest_names.append(String(who.get("name", "")))
	if cost < _BASE:
		return "It costs a minimum of %d jellybeans to plan a party." % _BASE
	if not _BEANS.take_beans(cost, true):
		return "You need %d jellybeans." % cost
	_party = {
		"until": when_unix + _LENGTH,
		"start": when_unix,
		"activities": activities,
		"layout": layout,
		"summary": summary_text,
		"cannon": 0,
		"catch": 0,
		"public": is_public,
		"theme": theme,
		"host": ToonRoster.selected_style().display_name(),
		"guests": guest_ids,
		"guest_names": guest_names,
	}
	_save()
	_announce()
	return ""


func _announce() -> void:
	_ensure()
	if String(_party.get("host", "")) == "" and float(_party.get("until", 0.0)) <= 0.0:
		return
	var until := float(_party.get("until", 0.0))
	ToonNet.share_party({
		"private": not bool(_party.get("public", false)),
		"guests": _party.get("guests", []),
		"name": String(_party.get("host", "")),
		"start": float(_party.get("start", 0.0)),
		"until": until,
		"activities": String(_party.get("summary", "")),
		"layout": String(_party.get("layout", "")),
	})


static func _bean_book() -> Dictionary:
	if visiting():
		return _visit
	return _party


static func _card(id: String) -> Dictionary:
	for card in _ACTIVITIES:
		if String(card.get("id", "")) == id:
			return card
	return {}


static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	if not _SAFE.has(_FILE):
		return
	var parsed: Variant = JSON.parse_string(_SAFE.read(_FILE))
	if parsed is Dictionary:
		_party = parsed


static func _save() -> void:
	_SAFE.write(_FILE, JSON.stringify(_party))
