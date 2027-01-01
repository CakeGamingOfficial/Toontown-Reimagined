extends Node3D

## The Party Gate, and the grounds behind it with the activities a party pays out.
## The district keeps the parties themselves, in party_hall.gd. This game's copy is party_book.gd.
## Parties are PartyHood, zone 18000. PartyLoader loads phase_13/dna/party_sz.dna
## and shifts the safe zone 10 units west. Activities sit on that grid.
## Cannon, trampoline, catch, tug, and cog pies pay the original jellybean amounts.

const _SAFE := preload("res://scenes/net/safe_file.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _PANEL := preload("res://scenes/estate/garden_panel.gd")
const _LOADING := preload("res://scenes/gui/loading_screen.gd")
const _SHOP := preload("res://scenes/parties/party_shop.gd")
const _BOOK := preload("res://scenes/parties/party_book.gd")
const _FINDER := preload("res://scenes/parties/party_finder.gd")
const _PLANNER := preload("res://scenes/parties/party_planner.gd")
const _EARNED := "user://party_beans.json"
const _GROUNDS := "res://scenes/playgrounds/party_grounds.tscn"
const _HOME := "res://scenes/playgrounds/toontown_central.tscn"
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

const _ACTIVITIES := [
	{"id": "cannon", "name": "Cannon"},
	{"id": "trampoline", "name": "Jellybean Trampoline", "rules": "Bounce as high as you can and collect the jellybeans!"},
	{"id": "jukebox", "name": "Jukebox"},
	{"id": "dance", "name": "Dance Floor"},
	{"id": "tug", "name": "Tug-of-War", "rules": "Tap left and right, one after the other. Match the target speed to pull the other Toon into the water!"},
	{"id": "fireworks", "name": "Fireworks", "rules": "Start the fireworks show? You can only do this once."},
	{"id": "catch", "name": "Party Catch", "rules": "Catch whatever falls out of the trees. Every catch is worth a jellybean. Dodge the anvils!"},
	{"id": "cog", "name": "Cog-O-War", "rules": "Throw pies to push the Cogs across the arena before time runs out!"},
]

## The party this Toon set off for, as it was then. party_book.gd has it as it is now.
static var _going: Dictionary = {}
## What this Toon has won at one party, because the cannon and the trees stop paying.
static var _purse: Dictionary = {}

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
var gate := false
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
var _peer := 0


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
	if current().is_empty():
		return
	if host.get_node_or_null("PartyGrounds") != null:
		return
	var here: Node = load("res://scenes/parties/toon_party.gd").new()
	here.name = "PartyGrounds"
	host.add_child(here)


## This Toon's own party has begun.
static func active() -> bool:
	return _BOOK.on(_BOOK.mine())


## TTChatInputSpeedChat.addInsidePartiesMenu. The host line is first. Activity
## lines follow ids 0 through 6, then decorations, then the cake line.
static func inside_lines() -> PackedStringArray:
	if current().is_empty():
		return PackedStringArray()
	var lines := PackedStringArray()
	if not visiting():
		lines.append("Welcome to my party!")
	lines.append("This party rules!")
	lines.append("Your party is fun!")
	lines.append("It's party time!")
	lines.append("Time is running out!")
	lines.append("No cogs allowed!")
	var acts: Dictionary[String, bool] = {}
	var decors: Dictionary[int, bool] = {}
	for piece: Dictionary in _SHOP.unpack(String(current()["layout"])):
		if String(piece["kind"]) == "a":
			acts[String(piece["station"])] = true
		else:
			decors[int(piece["id"])] = true
	if acts.has("jukebox"):
		lines.append("I like this song!")
		lines.append("This music is great!")
	if acts.has("cannon"):
		lines.append("Cannons are a blast!")
	if acts.has("trampoline"):
		lines.append("Watch me jump!")
		lines.append("Trampolines are fun!")
	if acts.has("catch"):
		lines.append("Let's play Catch!")
	if acts.has("dance"):
		lines.append("Let's dance!")
		lines.append("To the dance floor!")
	if acts.has("tug"):
		lines.append("Let's play Tug of War!")
	if acts.has("fireworks"):
		lines.append("Start the fireworks!")
		lines.append("These fireworks are beautiful!")
	if not decors.is_empty():
		lines.append("Nice decorations.")
		if decors.has(3):
			lines.append("I wish I could eat this cake!")
	return lines


static func hosting() -> bool:
	return not _BOOK.mine().is_empty()


## At somebody else's party.
static func visiting() -> bool:
	return not current().is_empty() and int(current()["av"]) != ToonRoster.avatar_id()


## The party this Toon is at or on the way to. Their own, if they have not picked one.
static func current() -> Dictionary:
	if float(_going.get("until", 0.0)) <= ToonNet.now():
		_going = {}
	if _going.is_empty():
		return _BOOK.mine() if active() else {}
	var found := _BOOK.find(_SHOP.key_of(_going))
	return _going if found.is_empty() else found


## Two parties use the same grounds. This tells them apart.
static func party_key() -> String:
	return _SHOP.key_of(current())


## Says which party the grounds are for. It has to be one this Toon may go to, and it has to be on.
static func visit_key(key: String) -> bool:
	var found := _BOOK.find(key)
	if not _BOOK.on(found):
		return false
	_going = found.duplicate(true)
	return true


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
			_board.connect("heard", _board_heard)
			_enter()
		for marker in _spots:
			if String(marker.get_meta("act")) == "jukebox" and get_node_or_null("PartyJukebox") == null:
				var juke := _JUKEBOX.new() as Node
				juke.name = "PartyJukebox"
				add_child(juke)
				juke.connect("closed", _release)
				juke.call("plug_in", _spot_name(marker), int(marker.get_meta("act_id", 0)))


func _enter() -> void:
	_peer = ToonNet.peer_id()
	_board.call("enter", party_key())


## The district turns a Toon away when a party is full or is not theirs to go to.
func _board_heard(_spot_id: String, kind: String, data: Dictionary) -> void:
	if kind != "door" or _ended:
		return
	match String(data.get("why", "")):
		"wait":
			get_tree().create_timer(1.0).timeout.connect(_enter)
		"full":
			_send_home("This party is full!", "%d Toons are already here. Please try again in a little while." % _SHOP.MOST)
		"private":
			_send_home("This party is private", "Only Toons who were invited can come in. Sorry!")
		_:
			_send_home("This party is not open", "It may be over, or it has not started yet.")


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
	if not _gate:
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
		_open_finder()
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


func _watch_clock(delta: float) -> void:
	_clock_wait -= delta
	if _clock_wait > 0.0 or _ended:
		return
	_clock_wait = 0.25
	# After a lost connection the district has to be told again who is here.
	if _board != null and _peer != ToonNet.peer_id() and _BOOK.known():
		_enter()
	var left := float(current().get("until", 0.0)) - ToonNet.now()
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
	_send_home("The party is over!", "Thanks for coming! It's time to go back to the playground.")


func _send_home(title: String, text: String) -> void:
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
	_panel.call("say", title, text)
	_layer.visible = true
	_add("OK", _go_home)
	get_tree().create_timer(10.0).timeout.connect(_go_home)


func _go_home() -> void:
	if not is_inside_tree() or bool(get_meta("gone_home", false)):
		return
	set_meta("gone_home", true)
	_going = {}
	_layer.visible = false
	_hold(false)
	load("res://scenes/playgrounds/playground_toon.gd").teleport_in = true
	_LOADING.change_to(_HOME)


func _say_alert(text: String) -> void:
	for node in get_tree().root.find_children("*", "SpeedChat", true, false):
		if node.has_method("alert"):
			node.call("alert", text)
			return


func _open_finder() -> void:
	_hold(true)
	_busy = true
	var finder := _FINDER.new()
	finder.name = "PartyFinder"
	add_child(finder)
	finder.closed.connect(_close)
	finder.go.connect(_go_to.bind(finder))
	finder.plan.connect(func() -> void:
		finder.queue_free()
		open_planner())


## Off to a party, unless it has just ended or been called off.
func _go_to(key: String, from: CanvasLayer) -> void:
	if not visit_key(key):
		return
	from.queue_free()
	_travel()


func _say(title: String, text: String) -> void:
	_panel.call("say", title, text)


func open_planner() -> void:
	if get_node_or_null("PartyPlanner") != null:
		return
	_hold(true)
	_busy = true
	var planner := _PLANNER.new()
	planner.name = "PartyPlanner"
	add_child(planner)
	planner.closed.connect(_close)
	planner.go.connect(_go_to.bind(planner))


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


func _travel() -> void:
	_layer.visible = false
	_hold(false)
	_busy = true
	var arrival = load("res://scenes/playgrounds/playground_toon.gd")
	arrival.teleport_in = true
	_LOADING.change_to(_GROUNDS)


func _stations() -> void:
	for piece: Dictionary in _SHOP.unpack(String(current().get("layout", ""))):
		_spot_at(String(piece["kind"]), int(piece["id"]), Vector2i(int(piece["x"]), 14 - int(piece["y"])), Vector2i(int(piece["w"]), int(piece["h"])))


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
			preload("res://scenes/liquids/liquids.gd").dress(placed)
			if station == "clock":
				_add_clock(marker)
			if kind == "d":
				preload("res://scenes/parties/party_decor.gd").dress(placed, id)
			return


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


## Where a Toon comes in: beside the middle of the grounds, on the nearest square with nothing on it.
static func arrival() -> Vector3:
	var pieces := _SHOP.unpack(String(current().get("layout", "")))
	var door := Vector2i(9, 6)
	var best := door
	var near := 99.0
	for y: int in _SHOP.ROWS:
		for x: int in _SHOP.COLS:
			var far := Vector2(Vector2i(x, y) - door).length()
			if far < near and _SHOP.fits(pieces, {"w": 1, "h": 1}, x, y):
				near = far
				best = Vector2i(x, y)
	return _grid(Vector2i(best.x, 14 - best.y), Vector2i.ONE) + Vector3(0.0, 2.0, 0.0)


static func _grid(at: Vector2i, size: Vector2i) -> Vector3:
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
	if id == "fireworks":
		_launch_fireworks()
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
	play.call("setup", body, origin, _earnings())


func _played(base_beans: int, message: String) -> void:
	_play = null
	_SAFE.write(_EARNED, JSON.stringify(_purse))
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
		paid = _BEANS.earn(paid)
	return paid


func _launch_fireworks() -> void:
	if bool(current().get("lit", false)):
		_show_note("The fireworks show is over.")
		return
	if get_parent().get_node_or_null("FireworkShow") != null:
		_show_note("The fireworks show has already started.")
		return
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


static func _earnings() -> Dictionary:
	var here := "%d@%s" % [ToonRoster.avatar_id(), party_key()]
	if _purse.is_empty() and _SAFE.has(_EARNED):
		var kept: Variant = JSON.parse_string(_SAFE.read(_EARNED))
		if kept is Dictionary:
			_purse = kept
	if String(_purse.get("at", "")) != here:
		_purse = {"at": here}
	return _purse


static func _card(id: String) -> Dictionary:
	for card in _ACTIVITIES:
		if String(card.get("id", "")) == id:
			return card
	return {}
