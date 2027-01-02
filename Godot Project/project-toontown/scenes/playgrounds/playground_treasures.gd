extends Node

## RegenTreasurePlannerAI places maxTreasures at empty points, then every
## spawnInterval seconds fills one empty point. A treasure stays where it is
## until someone grabs it. DistributedSZTreasureAI heals when laff is missing
## and DistributedTreasure.setReject flashes the picture when it is not.
##
## Online, the server decides all of that in treasure_board.gd and everyone sees the same
## treasures. On your own, or with a server that does not know about them, they are kept here.

const SHADOW_TEXTURE := "res://assets/neighborhoods/toontown_central/props/drop_shadow.png"
const GRAB_SOUND := "res://assets/audio/sfx/SZ_DD_treasure.ogg"
const REJECT_SOUND := "res://assets/audio/sfx/ring_miss.ogg"
const SCALE := 0.9
const GRAB_REACH := 2.15
const FLY_TIME := 1.0
## Seconds to wait for the server: between asking what lies here, before giving up on that, and
## for an answer about a treasure this Toon touched.
const _ASK_EVERY := 2.0
const _GIVE_UP := 5.0
const _ANSWER := 3.0
const _HOODS := {"tt": 2000, "dd": 1000, "dg": 5000, "mm": 4000, "br": 3000, "dl": 9000, "oz": 6000, "aa": 19000, "ff": 7000, "cn": 20000, "cn2": 20200, "cn3": 20000}
## A word in the name of what a hunt is for, and what lies there instead of the treats.
const _HUNTS := {"Bottle": "bottle", "Carrot": "carrot", "Chick": "chick", "Rubber Chicken": "rubber", "Lost Giggle": "giggle"}

var kind := ""

var _scene := ""
var _heal := 0
var _interval := 20.0
var _max := 0
var _points: Array[Vector3] = []
var _slots: Array[Dictionary] = []
var _wait := 20.0
var _grab: AudioStream
var _reject: AudioStream
## "alone" keeps its own, "asking" is waiting for the server, and "shared" shows the server's.
var _mode := "alone"
var _asked := 0.0
var _ask_left := 0.0
var _channel := ""
var _last: Dictionary = {}


static func attach(host: Node, playground: String) -> void:
	if host == null or host.get_node_or_null("PlaygroundTreasures") != null:
		return
	var treasures: Node = (load("res://scenes/playgrounds/playground_treasures.gd") as GDScript).new()
	treasures.name = "PlaygroundTreasures"
	treasures.set("kind", playground)
	host.add_child(treasures)


## How many spots a playground has, how many treasures lie there at most, and the seconds
## between new ones. The server reads these.
static func rules(playground: String) -> Dictionary:
	var treasures: Node = (load("res://scenes/playgrounds/playground_treasures.gd") as GDScript).new()
	treasures.set("kind", playground)
	treasures.call("_configure")
	var found := {"spots": (treasures.get("_points") as Array).size(), "most": treasures.get("_max"), "every": treasures.get("_interval")}
	treasures.free()
	return found


## DistributedSZTreasureAI.healAmount. Streets use the hood id (2000 is
## Toontown Central) so a joke door can heal the same amount.
static func heal_amount(playground: String) -> int:
	match playground:
		"dd", "dg", "mm":
			return 10
		"br", "dl":
			return 12
		_:
			return 3


static func heal_for_hood(hood: int) -> int:
	match hood:
		1000:
			return heal_amount("dd")
		3000:
			return heal_amount("br")
		4000:
			return heal_amount("mm")
		5000:
			return heal_amount("dg")
		9000:
			return heal_amount("dl")
		# The original had no joke doors in these two, so they heal like Minnie's Melodyland
		# and Donald's Dreamland.
		19000:
			return heal_amount("mm")
		7000:
			return heal_amount("dl")
		_:
			return heal_amount("tt")


var _look := 0.0
var _hunt := ""


func _ready() -> void:
	_configure()
	if _scene == "" or _points.is_empty():
		return
	if not ResourceLoader.exists(_scene):
		return
	var packed := load(_scene) as PackedScene
	if packed == null:
		return
	_grab = ToonAudio.stream(GRAB_SOUND)
	_reject = ToonAudio.stream(REJECT_SOUND)
	_build(packed)
	if ToonNet.networked():
		_mode = "asking"
	else:
		_fill()


func _fill() -> void:
	_mode = "alone"
	for _n in _max:
		_place_one()
	_wait = _interval


func _process(delta: float) -> void:
	if _slots.is_empty():
		return
	var player := _player()
	var toon := _toon()
	var camera := get_viewport().get_camera_3d()
	for slot in _slots:
		_tick(slot, delta, player, toon, camera)
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_dress_hunt()
	_listen(delta)
	if _mode != "alone":
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = _interval
		_place_one()


## What the server says lies here. It is asked again until it answers.
func _listen(delta: float) -> void:
	if not ToonNet.networked():
		if _mode != "alone":
			_clear()
			_fill()
		return
	var channel := "treasures:%d:%s" % [ToonNet.district_id(), kind]
	if channel != _channel:
		_channel = channel
		_asked = 0.0
		_ask_left = 0.0
		_last = {}
		if _mode == "shared":
			_clear()
			_mode = "asking"
	var state := ToonNet.latest(channel)
	if state.is_empty():
		_asked += delta
		_ask_left -= delta
		if _ask_left <= 0.0:
			_ask_left = _ASK_EVERY
			ToonNet.facility_act("treasure_look", {"kind": kind})
		if _mode == "asking" and _asked > _GIVE_UP:
			_fill()
		return
	if _mode != "shared":
		_clear()
		_mode = "shared"
		_last = {}
	if state != _last:
		_last = state
		_match(state)


func _clear() -> void:
	for slot in _slots:
		_put_away(slot)


func _match(state: Dictionary) -> void:
	var out := {}
	for row: Array in state.get("out", []):
		out[int(row[0])] = int(row[1])
	var took := {}
	for row: Array in state.get("took", []):
		took[int(row[0])] = int(row[1])
	for index: int in _slots.size():
		var slot := _slots[index]
		var number := int(slot.get("number", 0))
		if number > 0 and int(out.get(index, 0)) != number:
			slot["number"] = 0
			if String(slot["state"]) != "empty":
				_gone(slot, int(took.get(number, 0)))
	for index: int in out:
		if index >= 0 and index < _slots.size() and int(_slots[index].get("number", 0)) != int(out[index]):
			_show(index)
			_slots[index]["number"] = int(out[index])


## Somebody has it. It flies to them, and if that is this Toon it does them good.
func _gone(slot: Dictionary, peer: int) -> void:
	if peer == 0:
		_put_away(slot)
		return
	if peer == ToonNet.peer_id():
		_enjoy(_toon())
		_start_fly(slot)
		return
	_paint(slot, 0.0)
	_start_fly(slot)
	var remotes: Variant = _toon().get("_remotes") if _toon() != null else null
	slot["taker"] = remotes.call("actor_for", peer) if remotes is Object and is_instance_valid(remotes) else null
	slot["far"] = true


func _configure() -> void:
	_heal = heal_amount(kind)
	# The original kept 2 out in most playgrounds and 5 in the first ones, and filled one every
	# 15 or 20 seconds. The owner wanted more of them to find.
	match kind:
		"tt":
			_scene = "res://assets/neighborhoods/toontown_central/props/icecream_solid.glb"
			_heal = 3
			_interval = 10.0
			_max = 8
			# Two of the original's spots were past the fence here, and one was under the pond's floor.
			_points = _convert([[-59.9, -6.9, 0.84], [-90.6, -3.0, 0.5], [27.1, -93.5, 2.5], [94.2, 33.5, 4.0], [35.4, 43.1, 4.0], [67.1, 105.5, 2.5], [-99.15, -87.3407, 0.52499], [1.60586, -119.492, 3.025], [43.2026, -76.287, 3.025], [129.137, -61.9039, 2.525], [92.99, -158.399, 3.025], [111.749, -8.59927, 4.57466], [41.999, -30.2923, 4.025], [31.0649, -43.9149, 4.025], [10.0156, 105.218, 2.525], [50.0, 157.0, 3.025], [100.68, 93.9896, 2.525], [129.285, 58.6107, 2.525], [-28.6272, 85.9833, 0.525], [-107.0, 79.0, 0.525], [-132.528, 31.255, 0.025]])
		"dd":
			_scene = "res://assets/neighborhoods/donalds_dock/props/starfish_treasure_solid.glb"
			_heal = 10
			_interval = 10.0
			_max = 6
			# All of them lie on the sea floor. The last 12 are not from the original.
			_points = _convert([[52.9072, -23.4768, -12.09], [35.3827, -51.9196, -12.09], [17.4252, -57.3107, -12.09], [-0.716054, -68.5, -12.09], [-29.0169, -66.8887, -12.09], [-63.492, -64.2191, -12.09], [-72.2423, -58.3686, -12.09], [-97.9602, -42.8905, -12.09], [-102.215, -34.1519, -12.09], [-102.978, -4.09065, -12.09], [-101.305, 30.6454, -12.09], [-45.0621, -21.0088, -12.09], [-11.4043, -29.0816, -12.09], [2.33548, -7.71722, -12.09], [-8.643, 33.9891, -12.09], [-53.224, 18.1293, -12.09], [-99.7225, -8.1298, -12.09], [-100.457, 28.351, -12.09], [-76.7946, 4.21199, -12.09], [-64.9137, 37.5765, -12.09], [-17.6075, 102.135, -12.09], [-23.4112, 127.777, -12.09], [-11.3513, 128.991, -12.09], [-14.1068, 83.2043, -12.09], [53.2685, 24.3585, -12.09], [41.4197, 4.35384, -12.09], [-80.0, 20.0, -12.09], [-80.0, -22.0, -12.09], [20.0, 20.0, -12.09], [20.0, 40.0, -12.09], [40.0, -10.0, -12.09], [10.0, 38.0, -12.09], [-20.0, -45.0, -12.09], [10.0, -42.0, -12.09], [-50.0, -40.0, -12.09], [-80.0, -48.0, -12.09], [-60.0, -8.0, -12.09], [0.0, 50.0, -12.09]])
		"dg":
			_scene = "res://assets/neighborhoods/daisy_gardens/props/flower_treasure_solid.glb"
			_heal = 10
			_interval = 10.0
			_max = 6
			_points = _convert([[-49.0, 156.0, 0.0], [-59.0, 50.0, 0.0], [19.0, 16.0, 0.0], [76.0, 38.0, 1.1], [102.0, 121.0, 0.0], [69.0, 123.0, 0.0], [49.0, 105.0, 0.0], [24.0, 156.0, 0.0], [-27.0, 127.0, 0.0], [-56.0, 105.0, 0.0], [-40.0, 113.0, 0.0], [25.0, 114.0, 0.0], [-6.0, 84.0, 0.0], [19.0, 96.0, 0.0], [0.0, 114.0, 0.0], [-78.0, 157.0, 10.0], [-33.4, 218.2, 10.0], [57.0, 205.0, 10.0], [32.0, 77.0, 0.0], [-102.0, 101.0, 0.0]])
		"mm":
			_scene = "res://assets/neighborhoods/minnies_melodyland/props/music_treasure_solid.glb"
			_heal = 10
			_interval = 10.0
			_max = 6
			_points = _convert([[118.0, -39.0, 3.3], [118.0, 1.0, 3.3], [112.0, -22.0, 0.8], [108.0, -74.0, -4.5], [110.0, -65.0, -4.5], [102.0, 23.5, -4.5], [60.0, -115.0, 6.5], [-5.0, -115.0, 6.5], [-64.0, -77.0, 6.5], [-77.0, -44.0, 6.5], [-76.0, 3.0, 6.5], [44.0, 76.0, 6.5], [136.0, -96.0, -13.5], [85.0, -6.7, -13.5], [60.0, -95.0, -14.5], [72.0, 60.0, -13.5], [-55.0, -23.0, -14.5], [-21.0, 47.0, -14.5], [-24.0, -75.0, -14.5]])
		"br":
			_scene = "res://assets/neighborhoods/the_burrrgh/props/snowflake_treasure_solid.glb"
			_heal = 12
			_interval = 10.0
			_max = 6
			_points = _convert([[-108.0, 46.0, 6.2], [-111.0, 74.0, 6.2], [-126.0, 81.0, 6.2], [-74.0, -75.0, 3.0], [-136.0, -51.0, 3.0], [-20.0, 35.0, 6.2], [-55.0, 109.0, 6.2], [58.0, -57.0, 6.2], [-42.0, -134.0, 6.2], [-68.0, -148.0, 6.2], [-1.0, -62.0, 6.2], [25.0, 2.0, 6.2], [-133.0, 53.0, 6.2], [-99.0, 86.0, 6.2], [30.0, 63.0, 6.2], [-147.0, 3.0, 6.2], [-135.0, -102.0, 6.2], [35.0, -98.0, 6.2]])
		"dl":
			_scene = "res://assets/neighborhoods/donalds_dreamland/props/zzz_treasure_solid.glb"
			_heal = 12
			_interval = 10.0
			_max = 6
			_points = _convert([[86.0, 69.0, -17.4], [34.0, -48.0, -16.4], [87.0, -70.0, -17.5], [-98.0, 99.0, 0.0], [51.0, 100.0, 0.0], [-45.0, -12.0, -15.0], [9.0, 8.0, -15.0], [-24.0, 64.0, -17.2], [-100.0, -99.0, 0.0], [21.0, -101.0, 0.0], [88.0, -17.0, -15.0], [32.0, 70.0, -17.4], [53.0, 35.0, -15.8], [2.0, -30.0, -15.5], [-40.0, -56.0, -16.8], [-28.0, 18.0, -15.0], [-34.0, -88.0, 0.0]])
		"oz":
			_scene = "res://assets/neighborhoods/acorn_acres/props/acorn_treasure_solid.glb"
			_heal = 3
			_interval = 10.0
			_max = 8
			_points = _convert([[-156.9, -118.9, 0.025], [-35.6, 86.0, 1.25], [116.8, 10.8, 0.104], [-35.0, 145.7, 0.025], [-198.8, -45.1, 0.025], [-47.1, -25.5, 0.809], [59.15, 34.8, 1.767], [-81.02, -72.2, 0.026], [-167.9, 124.5, 0.025], [-226.7, -27.6, 0.025], [-16.0, -108.9, 0.025], [18.0, 58.5, 5.919], [91.4, 127.8, 0.025], [-86.5, -75.9, 0.025], [-48.751, -32.3, 1.143]])
			# acorn_acres.tscn sets its playground this far from the origin. Without it
			# the treasures were all under the grass.
			for index: int in _points.size():
				_points[index] += Vector3(60.0, 20.0, 0.0)
		"aa":
			_scene = "res://assets/neighborhoods/acorn_acres/props/acorn_treasure_solid.glb"
			_heal = 3
			_interval = 10.0
			_max = 8
			_points = _convert([[20, -48, 0.65], [-22, -70, 0.16], [52, -18, 0.44], [34, -72, 0.63], [40, -16, 0.21], [-50, 4, 0.05], [-108, -34, 0.99], [-42, -40, 0.18], [74, 46, 0.16], [52, 44, 0.11], [-46, 40, 0.09], [-24, 88, 0.49], [24, 88, 0.28], [-80, 44, 0.78], [98, -24, 0.94], [20, -96, 0.13], [-74, -72, 0.84], [-20, -112, 1.28], [-78, -30, 1.09], [60, -92, 0.32]])
		"ff":
			_scene = "res://assets/neighborhoods/funny_farm/playground_new/corn_treasure.glb"
			_heal = 3
			_interval = 10.0
			_max = 8
			_points = _convert([[20.0, -40.0, 0.29], [-20.0, -66.0, 0.74], [50.0, -20.0, 0.18], [34.0, -82.0, 0.27], [70.0, -40.0, 0.13], [100.0, -40.0, 0.42], [-108.0, -60.0, 0.05], [-50.0, -100.0, 0.05], [-46.0, -14.0, 0.05], [-75.0, 14.0, 0.26], [76.0, 10.0, 0.48], [-36.0, 52.0, 4.18], [36.0, 52.0, 4.14], [-16.0, 78.0, 4.05], [16.0, 78.0, 4.05], [-80.0, 70.0, 4.43], [80.0, 70.0, 4.26], [104.0, 30.0, 0.34], [-104.0, -20.0, 0.1], [20.0, -108.0, 0.39]])
		"cn":
			_scene = "res://assets/neighborhoods/acorn_acres/props/acorn_treasure_solid.glb"
			_heal = 10
			_interval = 10.0
			_max = 6
			_points = _convert([[90.0, 203.0, 0.05], [121.0, 201.0, 0.05], [120.0, 212.0, 0.05], [97.0, 199.0, 0.05], [113.0, 199.0, 0.05], [105.0, 200.0, 0.05], [106.0, 207.0, 0.05], [113.0, 206.0, 0.05], [98.0, 206.0, 0.05]])
		"cn2":
			_scene = "res://assets/neighborhoods/acorn_acres/props/acorn_treasure_solid.glb"
			_heal = 10
			_interval = 10.0
			_max = 6
			_points = _convert([[-100.0, 193.0, 0.05], [-69.0, 191.0, 0.05], [-70.0, 202.0, 0.05], [-93.0, 189.0, 0.05], [-77.0, 189.0, 0.05], [-85.0, 190.0, 0.05], [-84.0, 197.0, 0.05], [-77.0, 196.0, 0.05], [-92.0, 196.0, 0.05]])
		"cn3":
			_scene = "res://assets/neighborhoods/acorn_acres/props/acorn_treasure_solid.glb"
			_heal = 10
			_interval = 10.0
			_max = 8
			_points = _convert([[-40.0, -16.0, 0.05], [40.0, -20.0, 0.05], [-20.0, -40.0, 0.05], [20.0, -40.0, 0.05], [-74.0, -72.0, 0.05], [74.0, -72.0, 0.05], [-38.0, 30.0, 0.05], [38.0, 30.0, 0.05], [-40.0, 54.0, 0.05], [40.0, 54.0, 0.05], [-78.0, -22.0, 0.05], [78.0, -24.0, 0.05], [0.0, 2.0, 0.35], [-20.0, 26.0, 0.35], [20.0, 26.0, 0.35]])


func _convert(raw: Array) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for item in raw:
		var row: Array = item
		points.append(Vector3(float(row[0]), float(row[2]), -float(row[1])))
	return points


func _build(packed: PackedScene) -> void:
	for point in _points:
		var root := Node3D.new()
		root.name = "treasure_%d" % _slots.size()
		root.scale = Vector3(SCALE, SCALE, SCALE)
		add_child(root)
		root.global_position = point
		var model := packed.instantiate() as Node3D
		model.name = "model"
		root.add_child(model)
		var shadow := _shadow()
		root.add_child(shadow)
		var mats: Array[StandardMaterial3D] = []
		var colors: Array[Color] = []
		var modes: Array[int] = []
		_own(model, mats, colors, modes)
		var card := _billboard(model)
		var rest := Basis.IDENTITY
		if card != null:
			rest = card.global_transform.basis
		root.visible = false
		_slots.append({
			"root": root,
			"model": model,
			"shadow": shadow,
			"state": "empty",
			"home": point,
			"from": point,
			"elapsed": 0.0,
			"flash": 0.0,
			"inside": false,
			"mats": mats,
			"colors": colors,
			"modes": modes,
			"card": card,
			"rest": rest,
		})


func _tick(slot: Dictionary, delta: float, player: Node3D, toon: Node, camera: Camera3D) -> void:
	var state := String(slot["state"])
	if state == "empty":
		return
	var card := slot["card"] as Node3D
	if card != null:
		_face(slot, camera)
	else:
		var shaped := slot["model"] as Node3D
		if shaped != null:
			shaped.rotate_y(delta * 0.7)
	if state == "fly":
		_advance_fly(slot, delta, player)
		return
	if state == "asked":
		slot["elapsed"] = float(slot["elapsed"]) + delta
		if float(slot["elapsed"]) > _ANSWER:
			slot["state"] = "out"
			slot["inside"] = false
		return
	if state == "flash":
		_advance_flash(slot, delta)
		return
	if player == null:
		return
	var root := slot["root"] as Node3D
	var near := _near(root, player)
	if near and not bool(slot["inside"]):
		slot["inside"] = true
		_try(slot, toon)
	elif not near:
		slot["inside"] = false


func _try(slot: Dictionary, toon: Node) -> void:
	if toon == null or not toon.has_method("laff_missing") or not toon.has_method("heal"):
		return
	# A treat hunt wants these too, even from a Toon who feels fine.
	var tasks := ToonTasks.live()
	var hunting := tasks != null and tasks.wants_play("treat")
	if int(toon.call("laff_missing")) <= 0 and not hunting:
		_start_flash(slot)
		return
	if _mode == "shared":
		slot["state"] = "asked"
		slot["elapsed"] = 0.0
		ToonNet.facility_act("treasure_grab", {"kind": kind, "spot": _slots.find(slot), "number": int(slot["number"])})
		return
	_enjoy(toon)
	_start_fly(slot)


func _enjoy(toon: Node) -> void:
	if toon == null:
		return
	var tasks := ToonTasks.live()
	if tasks != null and tasks.wants_play("treat"):
		tasks.note_events([{"kind": "treat", "place": int(_HOODS.get(kind, 0))}])
	# The Sweet Tooth skill.
	toon.call("heal", _heal + preload("res://scenes/know_how/know_how.gd").treasure_laff())


func _start_flash(slot: Dictionary) -> void:
	slot["state"] = "flash"
	slot["flash"] = 0.0
	_play(_reject, slot["root"] as Node3D)


func _advance_flash(slot: Dictionary, delta: float) -> void:
	var t := float(slot["flash"]) + delta
	slot["flash"] = t
	_paint(slot, _darkness(t))
	if t >= 1.0:
		slot["state"] = "out"
		slot["flash"] = 0.0
		_paint(slot, 0.0)


func _darkness(t: float) -> float:
	# setReject fades to black over 0.8s, then back over 0.2s.
	if t <= 0.0 or t >= 1.0:
		return 0.0
	if t < 0.8:
		var into := t / 0.8
		return into * into
	var back := (t - 0.8) / 0.2
	var eased := 1.0 - (1.0 - back) * (1.0 - back)
	return 1.0 - eased


func _start_fly(slot: Dictionary) -> void:
	var root := slot["root"] as Node3D
	slot["state"] = "fly"
	slot["elapsed"] = 0.0
	slot["from"] = root.global_position
	slot["taker"] = null
	slot["far"] = false
	var shadow := slot["shadow"] as Node3D
	if shadow != null:
		shadow.visible = false
	_play(_grab, root)


func _advance_fly(slot: Dictionary, delta: float, player: Node3D) -> void:
	var root := slot["root"] as Node3D
	var elapsed := float(slot["elapsed"]) + delta
	slot["elapsed"] = elapsed
	var u := clampf(elapsed / FLY_TIME, 0.0, 1.0)
	u = u * u * (3.0 - 2.0 * u)
	var start: Vector3 = slot["from"]
	var target := start + Vector3(0.0, 3.0, 0.0)
	var taker: Variant = slot.get("taker") if bool(slot.get("far", false)) else player
	if is_instance_valid(taker):
		target = (taker as Node3D).global_position + Vector3(0.0, 3.0, 0.0)
	root.global_position = start.lerp(target, u)
	if elapsed < FLY_TIME:
		return
	_put_away(slot)


func _put_away(slot: Dictionary) -> void:
	var root := slot["root"] as Node3D
	root.visible = false
	root.global_position = slot["home"]
	slot["state"] = "empty"
	slot["number"] = 0
	var shadow := slot["shadow"] as Node3D
	if shadow != null:
		shadow.visible = true


## Some hunts are for a thing of their own, and one of those lies where each treat was.
func _dress_hunt() -> void:
	var tasks := ToonTasks.live()
	var hunt := ""
	if tasks != null:
		for job in tasks.open_parts(["treat"]):
			for word: String in _HUNTS:
				if (" %s " % String(job["part"].get("item", ""))).contains(" %s " % word):
					hunt = String(_HUNTS[word])
	if hunt == _hunt:
		return
	_hunt = hunt
	for slot in _slots:
		var model := slot["model"] as Node3D
		for child in model.get_children():
			if child is Node3D:
				(child as Node3D).visible = hunt == ""
		var root := slot["root"] as Node3D
		for kind_of: String in _HUNTS.values():
			var old := root.get_node_or_null(kind_of) as Node3D
			if old != null:
				old.visible = kind_of == hunt
		if hunt != "" and root.get_node_or_null(hunt) == null:
			root.add_child(_hunted(hunt))


func _hunted(hunt: String) -> Node3D:
	match hunt:
		"carrot":
			return _carrot()
		"chick":
			return _chick()
		"rubber":
			return _rubber()
		"giggle":
			return _giggle()
	return _bottle()


## A carrot halfway out of the ground, with a plug on a cord where its root should be.
func _carrot() -> Node3D:
	var whole := Node3D.new()
	whole.name = "carrot"
	whole.position.y = 0.15
	whole.rotation_degrees = Vector3(0.0, 0.0, 16.0)
	var orange := Color(1.0, 0.5, 0.1)
	_piece(whole, 0.5, 0.24, 1.7, 0.85, orange)
	_piece(whole, 0.3, 0.5, 0.18, 1.79, orange)
	for ring: float in [0.45, 0.95, 1.4]:
		var wide := 0.24 + 0.26 * ring / 1.7 + 0.015
		_piece(whole, wide, wide, 0.05, ring, Color(0.86, 0.38, 0.06))
	for leaf in 5:
		var around := leaf * TAU / 5.0
		var stalk := _piece(whole, 0.02, 0.13, 1.2, 2.35, Color(0.25, 0.7, 0.2))
		stalk.position += Vector3(cos(around) * 0.28, 0.0, sin(around) * 0.28)
		stalk.rotation = Vector3(sin(around) * 0.45, 0.0, -cos(around) * 0.45)
	# The cord lies on the grass beside it.
	var gray := Color(0.2, 0.2, 0.24)
	var cord := [Vector3(0.1, 0.1, 0.0), Vector3(0.7, 0.0, 0.35), Vector3(1.2, -0.15, 0.2), Vector3(1.6, -0.25, 0.5)]
	for index in cord.size() - 1:
		_stick(whole, cord[index], cord[index + 1], 0.06, gray)
	var ahead := (Vector3(1.6, -0.25, 0.5) - Vector3(1.2, -0.15, 0.2)).normalized()
	var end: Vector3 = cord[3]
	_stick(whole, end, end + ahead * 0.4, 0.2, gray)
	var across := ahead.cross(Vector3.UP).normalized() * 0.1
	for side: float in [-1.0, 1.0]:
		_stick(whole, end + ahead * 0.4 + across * side, end + ahead * 0.7 + across * side, 0.04, Color(0.86, 0.84, 0.7))
	return whole


## A small round chick, looking for the way home.
func _chick() -> Node3D:
	var whole := Node3D.new()
	whole.name = "chick"
	whole.rotation_degrees.y = randf_range(0.0, 360.0)
	whole.scale = Vector3.ONE * 1.25
	var fluff := Color(1.0, 0.86, 0.22)
	var beak := Color(1.0, 0.55, 0.1)
	_ball(whole, 0.62, Vector3(0.0, 0.8, 0.0), Vector3(1.0, 0.9, 1.12), fluff)
	_ball(whole, 0.46, Vector3(0.0, 1.55, 0.25), Vector3.ONE, fluff)
	_stick(whole, Vector3(0.0, 1.95, 0.2), Vector3(0.05, 2.25, 0.05), 0.05, fluff)
	_stick(whole, Vector3(0.0, 0.95, -0.55), Vector3(0.0, 1.3, -0.95), 0.16, fluff)
	var bill := _piece(whole, 0.0, 0.14, 0.32, 1.5, beak)
	bill.position.z = 0.82
	bill.rotation_degrees.x = 90.0
	for side: float in [-1.0, 1.0]:
		_ball(whole, 0.3, Vector3(0.58 * side, 0.85, -0.05), Vector3(0.45, 0.85, 1.2), Color(0.96, 0.76, 0.14))
		_ball(whole, 0.085, Vector3(0.18 * side, 1.66, 0.65), Vector3.ONE, Color(0.06, 0.05, 0.08))
		_stick(whole, Vector3(0.22 * side, 0.3, 0.05), Vector3(0.22 * side, 0.04, 0.05), 0.05, beak)
		_stick(whole, Vector3(0.22 * side, 0.04, 0.0), Vector3(0.22 * side, 0.04, 0.4), 0.07, beak)
	return whole


## A rubber chicken that landed on its head.
func _rubber() -> Node3D:
	var whole := Node3D.new()
	whole.name = "rubber"
	whole.position.y = 0.1
	whole.rotation_degrees = Vector3(0.0, randf_range(0.0, 360.0), 14.0)
	var skin := Color(1.0, 0.82, 0.3)
	var comb := Color(0.9, 0.16, 0.14)
	var feet := Color(1.0, 0.55, 0.12)
	_ball(whole, 0.34, Vector3(0.0, 0.34, 0.0), Vector3(0.9, 1.1, 1.0), skin)
	_stick(whole, Vector3(0.0, 0.5, 0.0), Vector3(0.05, 1.4, 0.0), 0.17, skin)
	_ball(whole, 0.5, Vector3(0.08, 1.75, 0.0), Vector3(0.9, 1.35, 0.95), skin)
	for index in 3:
		_ball(whole, 0.13, Vector3(-0.3 + index * 0.02, 0.18 + index * 0.17, 0.0), Vector3.ONE, comb)
	var bill := _piece(whole, 0.0, 0.11, 0.38, 0.32, feet)
	bill.position.x = 0.46
	bill.rotation_degrees.z = -90.0
	_ball(whole, 0.09, Vector3(0.4, 0.17, 0.0), Vector3(0.8, 1.4, 0.8), comb)
	for side: float in [-1.0, 1.0]:
		_ball(whole, 0.08, Vector3(0.24, 0.45, 0.2 * side), Vector3.ONE, Color(0.06, 0.05, 0.08))
		_ball(whole, 0.26, Vector3(0.05, 1.75, 0.44 * side), Vector3(0.7, 1.5, 0.4), Color(0.96, 0.72, 0.2))
		_stick(whole, Vector3(0.1, 2.3, 0.18 * side), Vector3(0.28, 3.0, 0.3 * side), 0.06, feet)
		for toe in 3:
			_stick(whole, Vector3(0.28, 3.0, 0.3 * side), Vector3(0.5 - toe * 0.2, 3.22, 0.3 * side + (0.1 if toe == 1 else 0.0)), 0.05, feet)
	return whole


## A giggle that got away, in a bubble.
func _giggle() -> Node3D:
	var whole := Node3D.new()
	whole.name = "giggle"
	_ball(whole, 0.85, Vector3(0.0, 1.5, 0.0), Vector3.ONE, Color(1.0, 0.8, 0.95, 0.34))
	_ball(whole, 0.14, Vector3(-0.34, 1.95, 0.5), Vector3(1.4, 0.8, 0.6), Color(1.0, 1.0, 1.0, 0.9))
	for row: Array in [["HEE", 1.68, Color(1.0, 0.86, 0.15)], ["HEE", 1.22, Color(1.0, 0.5, 0.75)]]:
		var laugh := Label3D.new()
		laugh.text = row[0]
		laugh.font = preload("res://assets/toons/fonts/ImpressBT.ttf")
		laugh.font_size = 96
		laugh.outline_size = 26
		laugh.outline_modulate = Color(0.4, 0.1, 0.35)
		laugh.pixel_size = 0.0066
		laugh.modulate = row[2]
		laugh.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		laugh.render_priority = 2
		laugh.outline_render_priority = 1
		laugh.position.y = row[1]
		whole.add_child(laugh)
	return whole


func _ball(whole: Node3D, wide: float, at: Vector3, stretch: Vector3, color: Color) -> void:
	var ball := _piece(whole, wide, wide, wide, at.y, color)
	var shape := SphereMesh.new()
	shape.radius = wide
	shape.height = wide * 2.0
	shape.radial_segments = 20
	shape.rings = 10
	ball.mesh = shape
	ball.position = at
	ball.scale = stretch


## A straight piece between two points.
func _stick(whole: Node3D, from: Vector3, to: Vector3, wide: float, color: Color) -> void:
	var piece := _piece(whole, wide, wide, from.distance_to(to), 0.0, color)
	piece.position = (from + to) * 0.5
	piece.quaternion = Quaternion(Vector3.UP, (to - from).normalized())


## A green bottle with a rolled-up note in it, leaning a little.
func _bottle() -> Node3D:
	var whole := Node3D.new()
	whole.name = "bottle"
	whole.position.y = 0.2
	whole.rotation_degrees = Vector3(0.0, 0.0, 28.0)
	whole.scale = Vector3.ONE * 1.3
	_piece(whole, 0.42, 0.42, 1.5, 0.95, Color(0.2, 0.75, 0.5, 0.55))
	_piece(whole, 0.16, 0.42, 0.4, 1.9, Color(0.2, 0.75, 0.5, 0.55))
	_piece(whole, 0.16, 0.16, 0.55, 2.35, Color(0.2, 0.75, 0.5, 0.55))
	_piece(whole, 0.19, 0.15, 0.35, 2.7, Color(0.72, 0.5, 0.28))
	_piece(whole, 0.17, 0.17, 1.2, 0.95, Color(1.0, 0.96, 0.82))
	return whole


func _piece(whole: Node3D, top: float, bottom: float, tall: float, height: float, color: Color) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = top
	shape.bottom_radius = bottom
	shape.height = tall
	shape.radial_segments = 16
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	if color.a < 1.0:
		look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.material_override = look
	piece.position.y = height
	whole.add_child(piece)
	return piece


func _place_one() -> void:
	var sitting := 0
	var empty: Array[int] = []
	for i in _slots.size():
		var state := String(_slots[i]["state"])
		if state == "out" or state == "flash":
			sitting += 1
		elif state == "empty":
			empty.append(i)
	if sitting >= _max or empty.is_empty():
		return
	_show(empty[randi() % empty.size()])


func _show(index: int) -> void:
	var slot: Dictionary = _slots[index]
	var root := slot["root"] as Node3D
	var home: Vector3 = slot["home"]
	root.global_position = home
	root.visible = true
	var shadow := slot["shadow"] as Node3D
	if shadow != null:
		shadow.visible = true
	slot["state"] = "out"
	slot["inside"] = false
	slot["flash"] = 0.0
	slot["elapsed"] = 0.0
	_paint(slot, 0.0)


func _near(root: Node3D, player: Node3D) -> bool:
	if root == null or player == null:
		return false
	var offset := player.global_position - root.global_position
	if absf(offset.y) > 4.0:
		return false
	offset.y = 0.0
	return offset.length() <= GRAB_REACH


func _face(slot: Dictionary, camera: Camera3D) -> void:
	if camera == null:
		return
	var card := slot["card"] as Node3D
	if card == null:
		return
	var rest: Basis = slot["rest"]
	_yaw(card, rest, camera.global_position)


func _yaw(node: Node3D, rest: Basis, target: Vector3) -> void:
	# Same yaw as the playground cards: the picture faces -Y.
	var face := Vector3(-rest.y.x, 0.0, -rest.y.z)
	var to_target := target - node.global_position
	to_target.y = 0.0
	if face.length() < 0.0001 or to_target.length() < 0.0001:
		return
	var angle := face.signed_angle_to(to_target, Vector3.UP)
	if absf(angle_difference(float(node.get_meta(&"billboard_yaw", 999.0)), angle)) < 0.02:
		return
	node.set_meta(&"billboard_yaw", angle)
	var turned := node.global_transform
	turned.basis = rest.rotated(Vector3.UP, angle)
	node.global_transform = turned


func _paint(slot: Dictionary, darkness: float) -> void:
	var mats: Array = slot["mats"]
	var colors: Array = slot["colors"]
	var modes: Array = slot["modes"]
	for i in mats.size():
		var mat := mats[i] as StandardMaterial3D
		if mat == null:
			continue
		var base: Color = colors[i]
		if darkness <= 0.001:
			mat.albedo_color = base
			mat.transparency = int(modes[i]) as BaseMaterial3D.Transparency
		else:
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_color = Color(base.r, base.g, base.b, base.a) * (1.0 - darkness)


func _own(node: Node, mats: Array[StandardMaterial3D], colors: Array[Color], modes: Array[int]) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null:
			mesh.material_override = null
			for surface in mesh.mesh.get_surface_count():
				var source := mesh.get_active_material(surface) as StandardMaterial3D
				if source == null:
					source = mesh.mesh.surface_get_material(surface) as StandardMaterial3D
				if source == null:
					continue
				var copy := source.duplicate() as StandardMaterial3D
				copy.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				copy.cull_mode = BaseMaterial3D.CULL_BACK
				# The mesh is the solid shape. The picture's transparent border
				# is not a second cutout.
				copy.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				copy.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
				copy.vertex_color_use_as_albedo = true
				mesh.set_surface_override_material(surface, copy)
				mats.append(copy)
				colors.append(copy.albedo_color)
				modes.append(int(copy.transparency))
	for child in node.get_children():
		_own(child, mats, colors, modes)


func _billboard(node: Node) -> Node3D:
	if node is Node3D and String(node.name).contains("__billboard"):
		return node as Node3D
	for child in node.get_children():
		var found := _billboard(child)
		if found != null:
			return found
	return null


func _shadow() -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.size = Vector2(8.0, 8.0)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.0, 0.0, 0.0, 0.5)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var texture := load(SHADOW_TEXTURE) as Texture2D
	if texture:
		material.albedo_texture = texture
	var shadow := MeshInstance3D.new()
	shadow.name = "shadow"
	shadow.mesh = mesh
	shadow.material_override = material
	shadow.position = Vector3(0.0, 0.025, 0.0)
	shadow.scale = Vector3(0.4, 0.4, 0.4)
	return shadow


func _play(stream: AudioStream, root: Node3D) -> void:
	if stream == null or root == null:
		return
	var player := ToonAudio.effect_3d()
	player.stream = stream
	player.max_distance = 80.0
	player.unit_size = 12.0
	root.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func _player() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("Player") as Node3D


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")
