extends "res://scenes/trolley/trolley_minigame.gd"

## Treasure Dive. Roll with left and right, swim toward your head with up,
## and float unless you are carrying a chest. The side camera follows your depth.
## The chests, the fish and the King Crabs are the same ones on every screen.

const _LAKE_FISH := preload("res://scenes/trolley/lake_fish.gd")
## The balloon fish floats through the first part of its clip and lets its air out in the second.
const _BALLOON_SWIMS := 94
const _BALLOON_BURSTS := Vector2i(110, 200)
## Treasures a toon must bring up, without a scratch, for a perfect game.
const _PERFECT_CHESTS := 2
const _LANES: Array[Dictionary] = [
	{"z": 25.0, "dir": 1.0},
	{"z": 16.0, "dir": -1.0},
	{"z": 6.0, "dir": 1.0},
	{"z": -4.0, "dir": -1.0},
	{"z": -15.0, "dir": 1.0},
	{"z": -23.0, "dir": -1.0},
]

# clown, PB&J, Bear Acuda, balloon, nurse shark, piano tuna.
# paced travel is multiplied by the hood speed. Bear and nurse are not.
# radius is the ball a toon runs into. ahead and above are how far it sits from the fish.
const _KINDS: Array[Dictionary] = [
	{"name": "clownfish", "scale": Vector3.ONE, "radius": 1.2, "ahead": 0.0, "above": 0.00, "travel": 8.0, "paced": true, "cry": "Clownfish", "stay": false},
	{"name": "pbjfish", "scale": Vector3.ONE, "radius": 1.0, "ahead": 0.0, "above": 0.00, "travel": 12.0, "paced": true, "cry": "PBJ_Fish", "stay": false},
	{"name": "bearacuda", "scale": Vector3(0.4, 1.7, 1.7), "radius": 5.1, "ahead": 1.7, "above": 5.95, "travel": 20.0, "paced": false, "cry": "Bear_Acuda", "stay": true},
	{"name": "balloonfish", "scale": Vector3(2.0, 2.0, 2.0), "radius": 0.4, "ahead": 0.0, "above": 0.00, "travel": 10.0, "paced": true, "cry": "BalloonFish", "stay": false},
	{"name": "nurseshark", "scale": Vector3(0.5, 1.7, 1.7), "radius": 1.7, "ahead": 1.7, "above": 0.00, "travel": 20.0, "paced": false, "cry": "Nurse_Shark", "stay": true},
	{"name": "pianotuna", "scale": Vector3(1.4, 1.4, 1.4), "radius": 1.4, "ahead": 0.0, "above": 0.00, "travel": 5.0, "paced": true, "cry": "Piano_Tuna", "stay": false},
]

# Seconds between spawns, one row per hood. Toontown Central through Dreamland.
const _SPAWN_TIME: Array[float] = [3.5, 3.0, 2.5, 2.0, 2.0, 1.5]

# low, high pairs for the six fish, six lanes, six hoods. 100 means that fish never spawns.
const _ODDS: Array = [
	[
		[0.0, 0.8, 0.8, 0.9, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.8, 0.8, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.7, 0.7, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.7, 0.7, 0.9, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.5, 0.5, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[100.0, 0.5, 0.5, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
	],
	[
		[0.0, 0.8, 0.8, 0.9, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.8, 0.8, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.7, 0.7, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.7, 0.7, 0.9, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 0.9, 1.0],
		[0.0, 0.4, 0.4, 0.8, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 0.8, 1.0],
		[100.0, 0.3, 0.3, 0.6, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 0.6, 1.0],
	],
	[
		[0.0, 0.7, 0.7, 0.9, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.6, 0.6, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.6, 0.6, 0.8, 100.0, 100.0, 0.8, 1.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.5, 0.5, 0.7, 100.0, 100.0, 0.7, 0.9, 100.0, 100.0, 0.9, 1.0],
		[0.0, 0.2, 0.2, 0.4, 100.0, 100.0, 0.4, 0.75, 100.0, 100.0, 0.75, 1.0],
		[100.0, 0.2, 0.2, 0.6, 100.0, 100.0, 0.6, 0.8, 100.0, 100.0, 0.8, 1.0],
	],
	[
		[0.0, 0.7, 0.7, 0.9, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.6, 0.6, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.6, 0.6, 0.8, 100.0, 100.0, 0.95, 1.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.5, 0.5, 0.7, 100.0, 100.0, 0.7, 0.85, 0.9, 0.95, 0.95, 1.0],
		[0.0, 0.2, 0.2, 0.4, 100.0, 100.0, 0.4, 0.75, 0.75, 0.85, 0.85, 1.0],
		[100.0, 0.2, 0.2, 0.6, 100.0, 100.0, 0.6, 0.8, 100.0, 100.0, 0.8, 1.0],
	],
	[
		[0.0, 0.7, 0.7, 0.9, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.45, 0.45, 0.9, 100.0, 100.0, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.2, 0.2, 0.5, 100.0, 100.0, 0.5, 0.95, 0.95, 1.0, 100.0, 100.0],
		[0.0, 0.1, 0.1, 0.3, 100.0, 100.0, 0.3, 0.75, 0.75, 0.8, 0.8, 1.0],
		[100.0, 100.0, 0.0, 0.15, 100.0, 100.0, 0.15, 0.4, 100.0, 100.0, 0.4, 1.0],
		[100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 0.0, 0.4, 100.0, 100.0, 0.6, 1.0],
	],
	[
		[0.0, 0.7, 0.7, 0.9, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.45, 0.45, 0.9, 100.0, 100.0, 0.9, 1.0, 100.0, 100.0, 100.0, 100.0],
		[0.0, 0.2, 0.2, 0.5, 100.0, 100.0, 0.5, 0.95, 0.95, 1.0, 100.0, 100.0],
		[0.0, 0.1, 0.1, 0.3, 100.0, 100.0, 0.3, 0.75, 0.75, 0.8, 0.8, 1.0],
		[100.0, 100.0, 0.0, 0.15, 100.0, 100.0, 0.15, 0.4, 100.0, 100.0, 0.4, 1.0],
		[100.0, 100.0, 100.0, 100.0, 100.0, 100.0, 0.0, 0.4, 100.0, 100.0, 0.6, 1.0],
	],
]

## Beans for a chest, before the playground's own multiplier, which this game never gets.
const _REWARD: Array[float] = [1.5, 1.8, 2.1, 2.4, 2.7, 3.0]
const _LEAST := 5.0
const _NOBODY := -1
const _BED := -36.0
## The toon is held at its middle. Its feet are this far behind and a chest this far ahead.
const _FEET := 2.0
const _ARMS := 3.0
## DistributedDivingGame's collision spheres. The toon's own is 1.4, one unit toward its head.
const _TOON_BALL := 1.4
const _CHEST_REACH := 3.11
const _BOAT_REACH := 9.15
const _BOAT_Z := 38.85
const _CRAB_REACH := 2.65
## Fish swim this much nearer the back of the lake than the toon does.
const _FISH_BEHIND := 1.1
## The fish set off while the rules are still up, so the lake is not empty at the start.
const _HEAD_START := 12.0
const _KING_CRAB := preload("res://scenes/trolley/king_crab.gd")
const _PANEL := preload("res://scenes/trolley/counter_panel.gd")
const _MAP := preload("res://scenes/trolley/diving_map.gd")

## The chests already pay more in the harder playgrounds, so the ride multiplies nothing.
var flat_score := true
var _x := -10.0
var _z := 36.0
## Upside down, the way everyone goes in.
var _roll := 180.0
var _xv := 0.0
var _zv := 0.0
var _freeze := 0.0
var _speed := 1.5
var _mix := 0
## Seconds on the lake's own clock, the same on every screen. Fish and crabs follow it.
var _sea := 0.0
var _began := 0.0
var _peer := 0
var _lead := true
var _next_roll_call := 0.0
var _chests: Array[Dictionary] = []
var _carry := -1
var _asked_chest := -10.0
var _asked_boat := -10.0
var _delivered := 0
# Treasures each rider brought up, and who has been hit.
var _brought: Dictionary[int, int] = {}
var _hurt: Array[int] = []
var _fish: Array[Dictionary] = []
var _crabs: Array[Dictionary] = []
var _map: _MAP
var _panel: _PANEL
var _swim: AudioStreamPlayer
var _lapping: AudioStreamPlayer
var _sky: Node3D
var _water: Node3D
var _front: Node3D
var _cliff_l: Node3D
var _cliff_r: Node3D
var _sky_scale := Vector3.ONE
var _water_scale := Vector3.ONE
var _front_scale := Vector3.ONE
var _cliff_l_scale := Vector3.ONE
var _cliff_r_scale := Vector3.ONE


func _init() -> void:
	title = "Treasure Dive"
	instructions = "Treasures will appear at the bottom of the lake.  Use the arrow keys to swim.  Avoid the fish and get the treasures up to the boat! Bring up 2 without being hit for a Perfect bonus!"
	duration = 65.0
	payout = _LEAST


func begin() -> void:
	super.begin()
	_lapping = _loop_sfx("AV_ambient_water", 0.2)
	_swim = _loop_sfx("diving_swim_loop", 0.0)
	_began = ToonNet.now()
	if party_size() > 1:
		# Every screen measures from the moment the rules came down.
		var until := float(int(ToonNet.trolley_row().get("rules_until", 0))) / 1000.0
		if until > 0.0:
			_began = until
	_panel.visible = true
	_map.visible = true
	_map.relayout()


func _build() -> void:
	var pattern := _pattern()
	_peer = ToonNet.peer_id()
	_speed = float(pattern[1])
	_mix = _hood_mix()
	duration = float(pattern[2])
	if party_size() > 1:
		instructions = "Treasures will appear at the bottom of the lake.  Use the arrow keys to swim.  Work together to get the treasures up to the boat! Bring up 2 without being hit for a Perfect bonus. If everyone brings one up, the whole group gets a bonus!"
	var lake := _show("res://assets/minigames/diving_game.glb")
	if lake != null:
		lake.position = _panda(0.0, 0.5, -41.0)
		lake.scale = Vector3(2.8, 2.73, 2.8)
		_place_boat(lake)
	_x = -10.0 + float(party_index()) * 5.0
	_make_toon(Vector3.ZERO)
	_toon.pose_swimming(false)
	_show_toon()
	# The others are placed first, so this game can roll them over afterward.
	_remotes.process_priority = -1
	_lay_chests()
	_plan_fish()
	for index in int(pattern[0]):
		_add_crab(index)
	# Panda setFov(45) is a horizontal angle. On a 4:3 window that is this
	# vertical angle. Keeping the height lets a wider window open sideways
	# instead of cropping the boat and the lake bottom.
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(45.0) * 0.5) / (4.0 / 3.0)))
	_camera.far = 1500.0
	_remember_backdrop(lake)
	_aim_camera()
	_hud.visible = false
	_panel = _PANEL.new()
	_hud.get_parent().add_child(_panel)
	_panel.add(Rect2(-1.17, 0.77, 0.3, 0.3), "Treasures\nRetrieved", Color(0.95, 0.65, 0.1), Color(0.0, 0.5, 0.0))
	_panel.visible = false
	_make_map()
	_note_rider(0.0)


func _process(delta: float) -> void:
	super._process(delta)
	if not _over:
		_show_others(delta)


func _on_view_resized() -> void:
	super._on_view_resized()
	if _map != null:
		_map.relayout()


func _play(delta: float) -> void:
	_tick_sea(delta)
	_roll_call()
	# The original slows by a hundredth every frame, at 60 frames a second.
	var slow := pow(0.99, delta * 60.0)
	_xv *= slow
	_zv *= slow
	var frozen := _freeze > 0.0
	if frozen:
		_freeze = maxf(_freeze - delta, 0.0)
	else:
		_steer(delta)
	_xv = clampf(_xv, -20.0, 20.0)
	_zv = clampf(_zv, -10.0, 10.0)
	_x += _xv * delta
	_z += _zv * delta + (-0.8 if _carry >= 0 else 0.8) * delta
	_bump_toons()
	_x = clampf(_x, -20.0, 20.0)
	_z = clampf(_z, -38.0, 36.0)
	_show_toon()
	if frozen:
		_toon.play_gesture("cringe", 1.0, true)
		_toon.set_locomotion(0.0, false, false, delta)
	elif _carry >= 0:
		_toon.pose_action("swim", 55.0 / 24.0)
	else:
		_toon.play_gesture("swim", 1.0, true)
		_toon.set_locomotion(0.0, false, false, delta)
	if _swim != null:
		var volume := clampf((absf(_xv) + absf(_zv)) / 15.0, 0.0, 1.0)
		_swim.volume_db = linear_to_db(maxf(volume, 0.001))
	_move_chests()
	_move_fish()
	_move_crabs()
	_touch_chest()
	_touch_boat()
	_touch_fish()
	_touch_crabs()
	_aim_camera()
	if _lapping != null:
		var deep := clampf(absf(maxf(_z + 3.0, -25.0) - 25.0) / 50.0 + 0.1, 0.0, 1.0)
		_lapping.volume_db = linear_to_db(pow(deep, 0.75))


## A shared clock when there is company, so a slow frame here cannot leave a fish behind.
func _tick_sea(delta: float) -> void:
	if party_size() > 1:
		_sea = maxf(ToonNet.now() - _began + _HEAD_START, _sea)
	else:
		_sea = maxf(_sea, _HEAD_START) + delta


## A chest held by someone who left goes back to the bottom, and the crabs get a new leader.
func _roll_call() -> void:
	if party_size() <= 1 or _sea < _next_roll_call:
		return
	_next_roll_call = _sea + 0.5
	var left := riders_left()
	_lead = left[0] == _peer
	for chest in _chests:
		if int(chest["holder"]) != _NOBODY and not left.has(int(chest["holder"])):
			_let_go(chest, float(chest["x"]), float(chest["z"]))


func _steer(delta: float) -> void:
	var move := _stick()
	var spin := 0.0
	if move.x < -0.1:
		spin -= 80.0
	if move.x > 0.1:
		spin += 80.0
	_roll += spin * delta
	var aim := _aim_of(_roll)
	if move.y > 0.1:
		_xv = aim.x * 8.0
		_zv = aim.y * 8.0
	elif move.y < -0.1:
		_xv = -aim.x * 4.0
		_zv = -aim.y * 4.0


## The way a toon's head points.
func _aim_of(roll: float) -> Vector2:
	return Vector2(sin(deg_to_rad(roll)), cos(deg_to_rad(roll)))


func _show_toon() -> void:
	var feet := Vector2(_x, _z) - _aim_of(_roll) * _FEET
	_toon.position = _panda(feet.x, -2.0, feet.y)
	_toon.rotation_degrees = Vector3(0.0, 0.0, -_roll)


## The others are told the roll in place of a heading. Nobody turns any other way here.
func _note_rider(_delta: float) -> void:
	if _remotes != null:
		_remotes.note(_roll, 0.0, false, false, not _toon.visible)


func _show_others(delta: float) -> void:
	for index in party_size():
		var peer := party_peer(index)
		var actor := _other(peer)
		if actor == null:
			continue
		var roll := RemoteToons.facing(actor)
		actor.rotation_degrees = Vector3(0.0, 0.0, -roll)
		actor.set_meta("roll", roll)
		if actor.remote_anim() == "cringe":
			continue
		actor.pose_swimming(false)
		if _chest_of(peer) >= 0:
			actor.pose_action("swim", 55.0 / 24.0)
		else:
			actor.set_locomotion(0.0, false, false, delta)


func _other(peer: int) -> ToonActor:
	if peer == _peer or _remotes == null:
		return null
	var actor := _remotes.actor_for(peer)
	return actor if actor != null and actor.visible else null


## The middle of someone else's toon, the point this game measures from.
func _middle_of(actor: ToonActor) -> Vector2:
	var roll := float(actor.get_meta("roll", 180.0))
	return Vector2(actor.position.x, actor.position.y) + _aim_of(roll) * _FEET


## Two balls to a toon, one ahead of its middle and one behind. They push apart.
func _bump_toons() -> void:
	for index in party_size():
		var actor := _other(party_peer(index))
		if actor == null:
			continue
		var there := _middle_of(actor)
		var their_aim := _aim_of(float(actor.get_meta("roll", 180.0)))
		for mine: float in [1.0, -1.0]:
			for theirs: float in [1.0, -1.0]:
				var gap := Vector2(_x, _z) + _aim_of(_roll) * mine - there - their_aim * theirs
				var short := _TOON_BALL * 2.0 - gap.length()
				if short > 0.0 and gap.length() > 0.001:
					_x += gap.normalized().x * short
					_z += gap.normalized().y * short


func _pattern() -> Array:
	match _RIDE.like_hood():
		1000:
			return [1.0, 1.3, 65.0, 1.0]
		5000:
			return [2.0, 1.2, 65.0, 1.0]
		4000:
			return [2.0, 1.0, 65.0, 1.0]
		3000, 9000:
			return [3.0, 1.0, 65.0, 1.0]
		_:
			return [1.0, 1.5, 65.0, 3.0]


func _hood_mix() -> int:
	match _RIDE.like_hood():
		1000:
			return 1
		5000:
			return 2
		4000:
			return 3
		3000:
			return 4
		9000:
			return 5
		_:
			return 0


func _place_boat(lake: Node3D) -> void:
	var boat := lake.find_child("boat", true, false) as Node3D
	if boat == null:
		return
	boat.reparent(self)
	boat.position = _panda(0.0, 3.0, 33.25)
	boat.scale = Vector3(2.8, 2.8, 2.8)


func _make_map() -> void:
	_map = _MAP.new()
	_map.visible = false
	_hud.get_parent().add_child(_map)
	var styles: Array[ToonStyle] = []
	var laffs: Array[Vector2i] = []
	for index in party_size():
		var style := ToonRoster.selected_style()
		var laff := Vector2i(15, 15)
		if party_peer(index) != _peer:
			var rider: Dictionary = _RIDE.riders[index]
			var look: Variant = rider.get("style", {})
			if look is Dictionary and not (look as Dictionary).is_empty():
				style = ToonStyle.from_dict(look)
			var state := ToonNet.latest("toon:%d" % party_peer(index))
			laff = Vector2i(int(state.get("hp", 15)), int(state.get("max_hp", 15)))
		else:
			var loadout := ToonLoadout.for_selected()
			if loadout != null:
				laff = Vector2i(loadout.hp, loadout.max_hp)
		styles.append(style)
		laffs.append(laff)
	_map.open(_chests.size(), styles, laffs)


func _lay_chests() -> void:
	for index in party_size():
		var chest := Node3D.new()
		add_child(chest)
		var box := _prop("res://assets/minigames/treasure.glb")
		if box == null:
			box = _box(Vector3(30.0, 20.0, 20.0), Color(0.85, 0.65, 0.15))
		chest.add_child(box)
		box.position = _panda(0.0, 0.0, -25.0)
		box.scale = Vector3(1.0, 1.0, 0.7)
		_chests.append({
			"node": chest,
			"holder": _NOBODY,
			"x": -15.0 + 10.0 * float(index),
			"z": _BED,
			"drop_from": _BED,
			"drop_at": 0.0,
			"sent_at": -1.0,
			"spot": 0.0,
			"free_at": 0.0,
		})
		_show_chest(_chests[index], 0.0, 1.0)


func _chest_of(peer: int) -> int:
	for index in _chests.size():
		if int(_chests[index]["holder"]) == peer:
			return index
	return -1


func _show_chest(chest: Dictionary, roll: float, amount: float) -> void:
	var node := chest["node"] as Node3D
	node.position = _panda(float(chest["x"]), -1.8 if int(chest["holder"]) != _NOBODY else 0.25, float(chest["z"]))
	node.rotation_degrees = Vector3(0.0, 0.0, -roll)
	node.scale = Vector3.ONE * 0.04 * maxf(amount, 0.001)


func _move_chests() -> void:
	for index in _chests.size():
		var chest := _chests[index]
		var holder := int(chest["holder"])
		var roll := 0.0
		var amount := 1.0
		if holder != _NOBODY:
			var middle := Vector2(_x, _z)
			roll = _roll
			if holder != _peer:
				var actor := _other(holder)
				if actor != null:
					middle = _middle_of(actor)
					roll = float(actor.get_meta("roll", 180.0))
				else:
					middle = Vector2(float(chest["x"]), float(chest["z"])) - _aim_of(roll) * _ARMS
			var hands := middle + _aim_of(roll) * _ARMS
			chest["x"] = clampf(hands.x, -20.0, 20.0)
			chest["z"] = hands.y
		elif float(chest["sent_at"]) >= 0.0:
			amount = _hop_chest(chest)
		else:
			# setTreasureDropped: ten seconds for 72 units, slow at first.
			var from := float(chest["drop_from"])
			var takes := maxf(10.0 * (from - _BED) / 72.0, 0.001)
			chest["z"] = lerpf(from, _BED, _ease_in(clampf((_sea - float(chest["drop_at"])) / takes, 0.0, 1.0)))
		_show_chest(chest, roll, amount)
		_map.put_chest(index, Vector2(float(chest["x"]), float(chest["z"]) - 1.0), amount)
	for index in party_size():
		if party_peer(index) == _peer:
			_map.put_face(index, Vector2(_x, _z), true)
			continue
		var actor := _other(party_peer(index))
		_map.put_face(index, _middle_of(actor) if actor != null else Vector2.ZERO, actor != null)


## Over the side of the boat, then growing again at a new place on the bottom.
func _hop_chest(chest: Dictionary) -> float:
	var age := _sea - float(chest["sent_at"])
	if age < 1.0:
		var from: Vector2 = chest["sent_from"]
		var at := from.lerp(Vector2(0.0, 40.0), age)
		chest["x"] = at.x
		# ProjectileInterval at 0.7 gravity.
		chest["z"] = at.y + 11.26 * age * (1.0 - age)
		return 1.0 - _ease_in(age)
	if age < 2.5:
		return 0.0
	chest["x"] = float(chest["spot"])
	chest["z"] = _BED
	if age >= 3.5:
		chest["sent_at"] = -1.0
		chest["drop_from"] = _BED
		return 1.0
	return _ease_in(age - 2.5)


func _let_go(chest: Dictionary, x: float, z: float) -> void:
	chest["holder"] = _NOBODY
	chest["x"] = clampf(x, -20.0, 20.0)
	chest["drop_from"] = maxf(z, _BED)
	chest["drop_at"] = _sea
	chest["free_at"] = _sea + 1.0
	_carry = _chest_of(_peer)


func _touch_chest() -> void:
	# The host decides who has it, so ask once and wait for the answer.
	if _carry >= 0 or _freeze > 0.0 or _sea - _asked_chest < 0.5:
		return
	var reach := Vector2(_x, _z) + _aim_of(_roll)
	for index in _chests.size():
		var chest := _chests[index]
		if int(chest["holder"]) != _NOBODY or float(chest["sent_at"]) >= 0.0 or _sea < float(chest["free_at"]):
			continue
		if reach.distance_to(Vector2(float(chest["x"]), float(chest["z"]))) < _CHEST_REACH:
			_asked_chest = _sea
			tell(["grab", index])
			return


func _touch_boat() -> void:
	if _carry < 0 or _freeze > 0.0 or _sea - _asked_boat < 0.5:
		return
	if (Vector2(_x, _z) + _aim_of(_roll)).distance_to(Vector2(0.0, _BOAT_Z)) < _BOAT_REACH:
		_asked_boat = _sea
		tell(["boat", _carry, randi() % 30 - 15])


func _heard(peer: int, note: Array) -> void:
	match String(note[0]):
		"grab":
			var chest := _chests[int(note[1])]
			if int(chest["holder"]) != _NOBODY or float(chest["sent_at"]) >= 0.0 or _chest_of(peer) >= 0:
				return
			chest["holder"] = peer
			_carry = _chest_of(_peer)
			_sfx("diving_treasure_pick_up")
		"boat":
			var chest := _chests[int(note[1])]
			if int(chest["holder"]) == peer:
				_deliver(chest, peer, float(note[2]))
		"hit":
			_hurt.append(peer)
			_flawless.erase(peer)
			_hit(peer, int(note[1]), float(note[2]), float(note[3]))
		"crab":
			_send_crab(note)


func _deliver(chest: Dictionary, peer: int, spot: float) -> void:
	chest["holder"] = _NOBODY
	chest["sent_at"] = _sea
	chest["sent_from"] = Vector2(float(chest["x"]), float(chest["z"]))
	chest["spot"] = spot
	_carry = _chest_of(_peer)
	score += 1
	_brought[peer] = int(_brought.get(peer, 0)) + 1
	if not _helped.has(peer):
		_helped.append(peer)
	if int(_brought[peer]) >= _PERFECT_CHESTS and not _hurt.has(peer) and not _flawless.has(peer):
		_flawless.append(peer)
	_panel.set_count(0, score)
	if peer == _peer:
		_delivered += 1
	# Three quarters of a chest is shared out and the last quarter goes to whoever brought it.
	var worth := 10.0 * _REWARD[_mix]
	payout = maxf(_LEAST, worth * (0.75 * float(score) / float(party_size()) + 0.25 * float(_delivered)))
	_sfx("diving_treasure_drop_off")


## The whole game's fish, worked out ahead from one shared number. DistributedDivingGameAI
## picks the two waits of each lane once and then repeats them.
func _plan_fish() -> void:
	for lane: Array in _ODDS[_mix]:
		for kind in 6:
			if float(lane[kind * 2]) < 1.0:
				_LAKE_FISH.ready_kind(_KINDS[kind]["name"])
	var tide := RandomNumberGenerator.new()
	tide.seed = shared_int(1 << 30)
	for lane in _LANES.size():
		var waits: Array[float] = [_SPAWN_TIME[_mix] + tide.randf(), _SPAWN_TIME[_mix] - 0.5 + tide.randf()]
		var at := 0.0
		var turn := 0
		while at < _HEAD_START + duration:
			var kind := _pick_kind(lane, tide.randf())
			var offset := tide.randi() % 10
			if kind >= 0:
				_add_fish(lane, kind, at, float(offset))
			at += waits[turn % 2]
			turn += 1


func _add_fish(lane: int, kind: int, at: float, offset: float) -> void:
	var span := float(_KINDS[kind]["travel"]) * 1.25
	if _KINDS[kind]["paced"]:
		span *= _speed
	var dir := float(_LANES[lane]["dir"])
	_fish.append({
		"node": null,
		"kind": kind,
		"dir": dir,
		"start": -30.0 * dir,
		"lane_z": float(_LANES[lane]["z"]),
		"born": at,
		"span": span,
		"offset": offset,
		"fled": -1.0,
		"done": false,
		"near": false,
		"x": 0.0,
		"z": 0.0,
		"radius": float(_KINDS[kind]["radius"]),
	})


func _pick_kind(lane: int, num: float) -> int:
	var row: Array = _ODDS[_mix][lane]
	for kind in 6:
		if num > float(row[kind * 2]) and num <= float(row[kind * 2 + 1]):
			return kind
	return -1


func _heading_of(kind: int, dir: float) -> float:
	match kind:
		1:
			return 15.0 * dir
		3:
			return 0.0
		5:
			return 0.0 if dir < 0.0 else 180.0
		_:
			return 90.0 * dir


func _move_fish() -> void:
	for item in _fish:
		var age := _sea - float(item["born"])
		if bool(item["done"]) or age < 0.0:
			continue
		var node := item["node"] as _LAKE_FISH
		var kind := int(item["kind"])
		if node == null:
			node = _LAKE_FISH.new()
			node.kind = _KINDS[kind]["name"]
			add_child(node)
			if kind == 3:
				node.loop(0, _BALLOON_SWIMS)
			node.scale = _KINDS[kind]["scale"]
			node.rotation_degrees.y = _heading_of(kind, float(item["dir"]))
			item["node"] = node
		var finished_swim := age >= float(item["span"])
		if float(item["fled"]) >= 0.0:
			finished_swim = _flee(item, node)
		else:
			_swim_fish(item, node, age)
		node.position = _panda(float(item["x"]), 0.6, float(item["z"]))
		if finished_swim:
			item["done"] = true
			node.queue_free()


func _swim_fish(item: Dictionary, node: Node3D, age: float) -> void:
	var kind := int(item["kind"])
	var offset := float(item["offset"])
	var along := clampf(age / float(item["span"]), 0.0, 1.0)
	item["x"] = float(item["start"]) + 50.0 * float(item["dir"]) * along
	item["z"] = float(item["lane_z"])
	if kind == 1:
		var wave := _ease_both(fmod(age / (5.0 * _speed * 1.25), 1.0)) * TAU
		item["z"] += sin(wave + offset * 3.0) * 3.0
	elif kind != 2 and kind != 4:
		item["z"] += (offset - 4.0) / 2.0 * along
	if kind == 3:
		node.scale = _balloon_scale(age, offset)
		item["radius"] = 0.2 * node.scale.x


## A fish that hit someone turns and hurries home. The balloon fish lets its air out instead.
func _flee(item: Dictionary, node: Node3D) -> bool:
	var kind := int(item["kind"])
	var age := _sea - float(item["fled"])
	if kind == 3:
		node.scale = Vector3(2.0, 2.0, 2.0) * maxf(1.0 - _ease_in(clampf((age - 1.0) / 0.8, 0.0, 1.0)), 0.001)
		return age >= 1.8
	var turning := 0.0 if kind == 1 else 0.4
	var home := 2.0 if kind == 1 else 1.5
	if kind != 1:
		var heading := _heading_of(kind, float(item["dir"]))
		var back := 180.0 - heading if kind == 5 else -heading
		node.rotation_degrees.y = lerpf(heading, back, clampf(age / turning, 0.0, 1.0))
	item["x"] = lerpf(float(item["fled_x"]), float(item["start"]), clampf((age - turning) / home, 0.0, 1.0))
	return age >= turning + home


func _balloon_scale(age: float, offset: float) -> Vector3:
	var wait_in := offset / 10.0 * 2.0 + 1.5
	var t := fmod(age, wait_in + 1.7) - wait_in
	var small := Vector3(2.0, 2.0, 2.0)
	# Panda's (5, 3, 5). Its Y is the depth, which is Z here.
	var big := Vector3(5.0, 5.0, 3.0)
	if t < 0.0:
		return small
	if t < 0.3:
		return small.lerp(big, _ease_both(t / 0.3))
	if t < 1.3:
		return big
	return big.lerp(small, _ease_both((t - 1.3) / 0.4))


## Only the moment of touching counts. Someone who thaws inside a shark can swim out of it.
func _touch_fish() -> void:
	var reach := Vector2(_x, _z) + _aim_of(_roll)
	for index in _fish.size():
		var item := _fish[index]
		if item["node"] == null or bool(item["done"]) or float(item["fled"]) >= 0.0:
			continue
		var spec := _KINDS[int(item["kind"])]
		var ball := Vector2(float(item["x"]) + float(spec["ahead"]) * float(item["dir"]), float(item["z"]) + float(spec["above"]))
		var wide := float(item["radius"]) + _TOON_BALL
		var near := reach.distance_to(ball) < sqrt(wide * wide - _FISH_BEHIND * _FISH_BEHIND)
		var entered := near and not bool(item["near"])
		item["near"] = near
		if entered and _freeze <= 0.0:
			_get_hit(index)


func _get_hit(what: int) -> void:
	_freeze = 3.0
	var hands := Vector2(_x, _z) + _aim_of(_roll) * _ARMS
	tell(["hit", what, hands.x, hands.y])


func _hit(peer: int, what: int, x: float, z: float) -> void:
	var held := _chest_of(peer)
	if held >= 0:
		_let_go(_chests[held], x, z)
	var volume := clampf(1.0 - Vector2(x, z).distance_to(Vector2(_x, _z) + _aim_of(_roll) * _ARMS) / 15.0, 0.0, 1.0)
	_sfx("diving_game_hit", volume)
	if what < 0:
		return
	var item := _fish[what]
	var spec := _KINDS[int(item["kind"])]
	_sfx(String(spec["cry"]), volume)
	if not bool(spec["stay"]) and float(item["fled"]) < 0.0:
		item["fled"] = _sea
		var fish := item["node"] as _LAKE_FISH
		if int(item["kind"]) == 3 and fish != null:
			fish.rotation_degrees.y = 180.0
			fish.play(_BALLOON_BURSTS.x, _BALLOON_BURSTS.y, 3.0)
		item["fled_x"] = float(item["x"])


func _add_crab(index: int) -> void:
	var crab := _KING_CRAB.new()
	add_child(crab)
	crab.scale = Vector3(1.0, 1.0, 0.3)
	var side := 20.0 if index % 2 == 0 else -20.0
	crab.position = _panda(side, 0.0, -40.0)
	_crabs.append({
		"node": crab,
		"x": side,
		"z": -40.0,
		"dir": -signf(side),
		"sent": -1.0,
		"done": 0.0,
		"asked": -10.0,
		"rang": true,
		"near": false,
	})


## One screen rolls for every crab. Where it goes depends on where the chests are, and a
## chest in someone's arms is never in quite the same place on two screens.
func _ask_crab(index: int) -> void:
	var crab := _crabs[index]
	crab["asked"] = _sea
	var middle := 0.0
	for chest in _chests:
		middle += float(chest["x"])
	middle /= float(_chests.size())
	var first := randi() % 10
	var second := randi() % 10
	var goal := int(middle + float(crab["dir"]) * float(first) / 10.0 * 12.0 + 4.0)
	# The original sends a crab that would pass the left edge to the right one.
	if goal > 20 or goal < -20:
		goal = 20
	tell(["crab", index, first, second, goal, _sea])


func _send_crab(note: Array) -> void:
	var crab := _crabs[int(note[1])]
	var first := float(note[2]) / 10.0
	var second := float(note[3]) / 10.0
	crab["from"] = float(crab["x"])
	crab["goal"] = float(note[4])
	crab["peak"] = -35.0 + 5.0 * second
	crab["sent"] = float(note[5]) + first + second + 1.0
	crab["walk"] = 1.0 + first * 2.0
	crab["hop"] = 0.5 + second
	crab["done"] = float(crab["sent"]) + float(crab["walk"]) + float(crab["hop"]) * 2.0
	crab["dir"] = -float(crab["dir"])
	crab["rang"] = false


func _move_crabs() -> void:
	for index in _crabs.size():
		var crab := _crabs[index]
		if float(crab["sent"]) >= 0.0:
			var age := _sea - float(crab["sent"])
			var walk := float(crab["walk"])
			var hop := float(crab["hop"])
			crab["x"] = lerpf(float(crab["from"]), float(crab["goal"]), _ease_in(clampf(age / walk, 0.0, 1.0)))
			crab["z"] = -40.0
			if age > walk + hop:
				crab["z"] = lerpf(float(crab["peak"]), -40.0, _ease_both(clampf((age - walk - hop) / hop, 0.0, 1.0)))
			elif age > walk:
				crab["z"] = lerpf(-40.0, float(crab["peak"]), _ease_out((age - walk) / hop))
			if age > walk and not bool(crab["rang"]):
				crab["rang"] = true
				_sfx("King_Crab", clampf(1.0 - Vector2(float(crab["x"]) - _x, float(crab["z"]) - _z).length() / 25.0, 0.0, 1.0))
		(crab["node"] as Node3D).position = _panda(float(crab["x"]), 0.0, float(crab["z"]))
		if _lead and _sea >= float(crab["done"]) and _sea - float(crab["asked"]) > 1.0:
			_ask_crab(index)


func _touch_crabs() -> void:
	var reach := Vector2(_x, _z) + _aim_of(_roll)
	for crab in _crabs:
		var near := reach.distance_to(Vector2(float(crab["x"]), float(crab["z"]) + 1.0)) < _CRAB_REACH
		var entered := near and not bool(crab["near"])
		crab["near"] = near
		if entered and _freeze <= 0.0:
			_get_hit(-1)


## Panda's easeIn, easeOut and easeInOut.
func _ease_in(t: float) -> float:
	return (3.0 - t) * t * t * 0.5


func _ease_out(t: float) -> float:
	return (3.0 - t * t) * t * 0.5


func _ease_both(t: float) -> float:
	return (3.0 - 2.0 * t) * t * t


func _aim_camera() -> void:
	var height := _z + 3.0
	if height < -25.0:
		height = -25.0
	_camera.position = _panda(0.0, -54.0, height)
	var ahead := _camera.position + Vector3(0.0, 0.0, -1.0)
	if _camera.global_position.distance_squared_to(ahead) > 0.04:
		_camera.look_at(ahead, Vector3.UP)
	_fit_backdrop()


func _remember_backdrop(lake: Node3D) -> void:
	if lake == null:
		return
	_sky = lake.find_child("sky", true, false) as Node3D
	_water = lake.find_child("seawater", true, false) as Node3D
	_front = lake.find_child("sea_front", true, false) as Node3D
	_cliff_l = lake.find_child("cliff_a", true, false) as Node3D
	_cliff_r = lake.find_child("cliff_b", true, false) as Node3D
	if _sky != null:
		_sky_scale = _sky.scale
	if _water != null:
		_water_scale = _water.scale
	if _front != null:
		_front_scale = _front.scale
	_paint_lake(_water as MeshInstance3D, _front as MeshInstance3D)
	if _cliff_l != null:
		_cliff_l_scale = _cliff_l.scale
	if _cliff_r != null:
		_cliff_r_scale = _cliff_r.scale


## The painted lake is replaced by one with the same colors and light as the rest of the
## game's water. The front card only tints what is behind it.
func _paint_lake(back: MeshInstance3D, front: MeshInstance3D) -> void:
	if back == null or front == null:
		return
	var box := front.global_transform * front.get_aabb()
	var solid := load("res://scenes/liquids/lake_side.gdshader") as Shader
	var thin := Shader.new()
	thin.code = solid.code.replace("cull_disabled;", "cull_disabled, blend_mix, depth_draw_never;").replace("//FRONT", "ALPHA = clamp(0.1 + down * 0.12 + beam * 0.12 + line * 0.7, 0.0, 1.0) * step(0.0, under);")
	for piece: MeshInstance3D in [back, front]:
		var paint := ShaderMaterial.new()
		paint.shader = thin if piece == front else solid
		paint.set_shader_parameter("ripples", load("res://assets/liquids/ripples.png"))
		paint.set_shader_parameter("surface", box.end.y)
		paint.set_shader_parameter("floor_y", box.position.y)
		piece.material_override = paint


func _fit_backdrop() -> void:
	var view := get_viewport().get_visible_rect().size
	if view.y < 1.0:
		return
	var aspect := view.x / view.y
	var half_angle := atan(tan(deg_to_rad(_camera.fov) * 0.5) * aspect)
	# The sky sits a little farther from the camera than the swimmer.
	var world_half := 56.0 * tan(half_angle) * 1.05
	var local_half := world_half / 2.8
	_stretch_card(_sky, _sky_scale, 8.767, local_half, 1.3)
	_stretch_card(_water, _water_scale, 8.131, local_half)
	_stretch_card(_front, _front_scale, 8.814, local_half)
	_stretch_side(_cliff_l, _cliff_l_scale, -8.153, -5.604, -local_half)
	_stretch_side(_cliff_r, _cliff_r_scale, 8.130, 5.577, local_half)


func _stretch_card(node: Node3D, base: Vector3, half_extent: float, needed: float, floor_scale: float = 1.0) -> void:
	if node == null or half_extent <= 0.0:
		return
	var widen := maxf(needed / half_extent, floor_scale)
	node.scale = Vector3(base.x * widen, base.y, base.z)


func _stretch_side(node: Node3D, base: Vector3, outer: float, inner: float, needed: float) -> void:
	if node == null:
		return
	var span := inner - outer
	if absf(span) < 0.001:
		return
	if absf(needed) < absf(outer):
		needed = outer
	var widen := (inner - needed) / span
	node.scale = Vector3(base.x * widen, base.y, base.z)
	node.position.x = inner - widen * inner
