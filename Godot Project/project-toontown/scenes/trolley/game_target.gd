extends "res://scenes/trolley/trolley_minigame.gd"

## Toon Slingshot. Pound left and right to build power, pause to launch, then
## hold down for the umbrella and steer onto a colored target. The best landing
## is kept across the three rounds. A round ends when every toon has landed.

const _HELP := preload("res://scenes/gui/color_help.gd")
const _RED := Color(1.0, 0.0, 0.0, 0.5)
const _GREEN := Color(0.0, 1.0, 0.0, 0.5)
const _BLUE := Color(0.0, 0.0, 1.0, 0.5)
const _YELLOW := Color(1.0, 1.0, 0.0, 0.5)
const _PURPLE := Color(0.75, 0.0, 1.0, 0.5)
const _ORANGE := Color(1.0, 0.6, 0.0, 0.5)
const _FIELD_W := 450.0
const _FIELD_L := 1110.0
const _MAX_X := 135.0
const _MAX_Y := 900.0
const _GRAVITY := 12.5
const _FALL_GRAVITY := 4.0
const _STALL := 30.0
const _AIR := 0.1
const _CHUTE := 0.11
const _STEER := 15.0
const _TRAMP_Z := 3.6
## Two toons in the air push apart at this distance.
const _BUMP := 3.0
## Seconds everyone spends looking at the scores.
const _SCORE_TIME := 5.0
const _ROUNDS := 3
const _PANEL := preload("res://scenes/trolley/sling_panel.gd")
const _SHADOW := preload("res://assets/neighborhoods/toontown_central/props/drop_shadow.png")
## One umbrella color for each seat.
const _CLOTHS: Array[Texture2D] = [
	null,
	preload("res://assets/minigames/umbrella_blue.png"),
	preload("res://assets/minigames/umbrella_red.png"),
	preload("res://assets/minigames/umbrella_yellow.png"),
]
## The haze is everywhere, and gets thick in the two layers of clouds.
const _HAZE := Color(0.75, 0.8, 1.0)
const _HAZE_FAR := 600.0
const _CLOUD_FAR := 200.0
const _LOW_CLOUD := 100.0
const _HIGH_CLOUD := 126.0
const _CLOUD_DEEP := 20.0
## The hardest anyone can pull the band.
const _MOST := 120.0

## The targets are already worth more in the harder playgrounds, so the ride multiplies nothing.
var flat_score := true

var _counts: Array[int] = [8, 4, 2, 0]
var _values: Array[int] = [10, 16, 21, 28]
var _sizes: Array[float] = [31.0, 15.0, 7.0, 3.5]
var _colors: Array[Color] = [_RED, _GREEN, _BLUE, _YELLOW]
var _parts: Array[int] = [2, 2, 2, 1]
var _jump_size := 10.0
var _jump_num := 2
var _rings: Array[Dictionary] = []
var _tramps: Array[Dictionary] = []
var _phase := "pound"
var _x := 10.0
var _y := 0.0
var _z := 1.0
var _home_x := 10.0
var _power := 10.0
## What the bar shows and what launches. It only moves on a key press, though _power leaks away.
var _bar_power := 10.0
var _stretch := 10.0
var _stretch_x := 0.0
var _aim_x := 0.0
var _speed := 0.0
var _side := 0.0
var _vz := 0.0
var _drift_x := 0.0
var _drift_y := 0.0
var _can_left := true
var _can_right := true
var _pressed_at := -1.0
var _ticker := 0.0
var _clock := 10
var _clock_left := 1.0
var _force := false
var _on_tramp := false
var _bounces := 0
var _butt := false
var _landed := 0
var _round := 1
var _score_left := 0.0
var _rubber: AudioStreamPlayer
var _flutter: AudioStreamPlayer
## An umbrella for each toon, by peer: node, open and closed.
var _umbrellas: Dictionary = {}
var _chute_basis := Basis.IDENTITY
## The rubber band of each seat, and the soft shadow on the sand under each toon.
var _bands: Array[MeshInstance3D] = []
var _shadows: Array[MeshInstance3D] = []
## What each of the others was last seen doing, by peer.
var _shown: Dictionary[int, String] = {}
var _low_clouds: StandardMaterial3D
var _high_clouds: StandardMaterial3D
var _mist: ColorRect
var _world: Environment
var _wind: AudioStreamPlayer
var _in_clouds := false
var _marker: MeshInstance3D
var _dance := ""
## The camera glides between places: how far back, how high, its pitch, and its way around the toon.
var _view := Vector4(25.0, 7.0, -15.0, 0.0)
var _view_from := Vector4(25.0, 7.0, -15.0, 0.0)
var _view_to := Vector4(25.0, 7.0, -15.0, 0.0)
var _view_age := 0.0
var _view_time := 0.0
var _panel: _PANEL
## The blue of the sky, a lid over the desert.
var _sky_cards: Array[Node3D] = []
var _seated := false
var _me := 0
var _reported := false
## The last round each rider has finished looking at.
var _done: Dictionary = {}
# Who landed on a target, round by round.
var _hits: Dictionary[int, Array] = {}


func _init() -> void:
	title = "Toon Slingshot"
	instructions = "Land on targets to score points. Hit a target in every round for a Perfect bonus!"
	if party_size() > 1:
		instructions += " If everyone hits one in the same round, the whole group gets a bonus!"


## There is no clock here. A round waits for its toons, and each toon has its own countdown.
func begin() -> void:
	super.begin()
	_hold_clock = true
	_clock_face.visible = false


func _build() -> void:
	_me = ToonNet.peer_id()
	_pattern()
	_desert()
	_lay_targets()
	_home_x = _line()
	_x = _home_x
	_make_toon(_panda(_x, 0.0, 1.0))
	_toon.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	for index in party_size():
		_spawn("res://assets/minigames/slingshot_sling.glb", _seat_x(index), 10.0, 0.0)
		_add_band()
		_shadows.append(_make_shadow())
	# The others are placed first, so this game can lay them flat in the air afterward.
	_remotes.process_priority = -1
	_hold_chute(_me, _toon, "closed")
	# The old camera was 80 degrees across on a square screen, which is this tall.
	_camera.fov = 64.0
	_camera.near = 0.5
	_camera.far = 700.0
	_sky()
	_rubber = _loop_sfx("target_stretching_aim_loop", 0.001)
	_wind = _loop_sfx("target_wind_fly_loop", 0.001)
	_panel = _PANEL.new()
	_hud.visible = false
	_mist = ColorRect.new()
	_mist.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mist.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mist.color = Color(1.0, 1.0, 1.0, 0.0)
	_hud.get_parent().add_child(_mist)
	_hud.get_parent().add_child(_panel)
	for index in party_size():
		_panel.rows.append({"name": party_name(index), "points": 0, "mine": party_peer(index) == _me})
	if party_size() == 1 and ToonRoster.selected_style() != null:
		_panel.rows[0]["name"] = ToonRoster.selected_style().display_name()
	_enter_pound()
	_put_toon()
	# The rules are read in front of the slingshots.
	_view_from = Vector4(38.0, 13.0, -13.0, 0.0)
	_view = _view_from
	_watch(0.0)


func _play(delta: float) -> void:
	var phase := _phase
	if phase == "score":
		_score_left -= delta
		_celebrate()
		_put_toon()
		_watch(delta)
		if _score_left <= 0.0:
			_finish_round()
		return
	if phase == "pound":
		_pound(delta)
	else:
		_fly(delta, phase)
	_put_toon()
	_watch(delta)


## The next round starts for everyone together, once the last toon is down and has seen its score.
func _finish_round() -> void:
	if not _reported:
		_reported = true
		tell(["done", _round])
		if riders_left().size() > 1:
			_panel.help = "Waiting for the other toons"
	for peer in riders_left():
		if int(_done.get(peer, 0)) < _round:
			return
	if _round >= _ROUNDS:
		payout = maxf(1.0, float(score))
		_end()
		return
	_round += 1
	_enter_pound()


func _heard(peer: int, note: Array) -> void:
	if String(note[0]) == "done":
		_done[peer] = int(note[1])
		return
	if bool(note[2]):
		_count_hit(peer, int(note[3]))
	for index in party_size():
		if party_peer(index) == peer:
			_panel.rows[index]["points"] = int(note[1])


## A target in all three rounds is a perfect game. Everyone on a target in one round is a
## group bonus.
func _count_hit(peer: int, round_number: int) -> void:
	var made: Array = _hits.get_or_add(peer, [])
	if not made.has(round_number):
		made.append(round_number)
	if made.size() >= _ROUNDS and not _flawless.has(peer):
		_flawless.append(peer)
	for other in riders_left():
		if not (_hits.get(other, []) as Array).has(round_number):
			return
	_helped = riders_left()


## Tells the others what this toon is doing. None of it is walking, so a speed would say nothing.
func _note_rider(_delta: float) -> void:
	if _remotes == null or _toon == null or not is_instance_valid(_toon):
		return
	var doing := _phase
	if doing == "bounce" and _butt:
		doing = "butt"
	elif doing == "score":
		doing = "butt" if _dance != "" else ("win" if _landed > 1 else "lose")
	_remotes.note_anim(RemoteToons.facing(_toon), "sling-" + doing)


## Runs while the rules are up too, so nobody stands around next to a slingshot.
func _process(delta: float) -> void:
	super._process(delta)
	if _over:
		return
	if not playing:
		_note_rider(delta)
		_settle(delta)
		_put_toon()
		_watch(delta)
	for index in party_size():
		var peer := party_peer(index)
		var actor := _toon if peer == _me else _remotes.actor_for(peer)
		if actor != null and (not is_instance_valid(actor) or not actor.visible):
			actor = null
		var doing := "sling-pound" if peer == _me and _phase == "pound" else ""
		if peer != _me and actor != null:
			doing = String(actor.get_meta("sling", ""))
			_pose_other(peer, actor, doing, delta)
		if actor != null:
			_raise_chute(peer, actor)
		_draw_band(index, actor if doing == "sling-pound" else null)
		_drop_shade(index, actor)


## Everyone else goes through the same poses as the toon that is played here.
func _pose_other(peer: int, actor: ToonActor, doing: String, delta: float) -> void:
	if doing == "":
		return
	var fresh := String(_shown.get(peer, "")) != doing
	_shown[peer] = doing
	match doing:
		"sling-pound":
			if fresh:
				_hold_chute(peer, actor, "closed")
				actor.set_swimming(false)
				actor.release_pose()
				actor.play_gesture("sit-start", 1.0, false)
			elif actor.gesture_finished() and not bool(actor.get_meta("seated", false)):
				actor.set_meta("seated", true)
				actor.play_gesture("sit", 1.0, true)
		"sling-fly":
			if fresh:
				_hold_chute(peer, actor, "closed")
				_sfx("target_launch", 0.4)
			actor.set_swimming(true)
			_lie_flat(actor)
		"sling-fall":
			if fresh:
				_hold_chute(peer, actor, "open")
				actor.set_swimming(false)
				actor.play_gesture("jump", 1.0, true)
				_sfx("target_chute", 0.35)
		"sling-bounce":
			if fresh:
				_hold_chute(peer, actor, "none")
				actor.set_swimming(false)
				actor.play_gesture("land", 1.0, false)
			_rest(actor, delta)
		"sling-butt":
			if fresh:
				_hold_chute(peer, actor, "none")
				actor.set_swimming(false)
				actor.play_gesture("slip-forward", 1.0, false)
				_sfx("target_impact_grunt1", 0.35)
		"sling-win", "sling-lose":
			if fresh:
				_hold_chute(peer, actor, "none")
				actor.set_swimming(false)
				actor.play_gesture("victory" if doing == "sling-win" else "sad-neutral", 1.0, true)
	if fresh:
		actor.set_meta("seated", false)
		actor.show_shadow(false)


## Nothing left to play, so the toon just stands.
func _rest(actor: ToonActor, delta: float) -> void:
	if actor.gesture_finished():
		actor.clear_gesture()
		actor.set_locomotion(0.0, false, false, delta)


## Swimming bobs up and down, which a toon flying through the air does not.
func _lie_flat(actor: ToonActor) -> void:
	actor.show_shadow(false)


func _make_shadow() -> MeshInstance3D:
	var body := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(4.2, 4.2)
	body.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.5)
	mat.albedo_texture = _SHADOW
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.render_priority = 3
	body.material_override = mat
	body.visible = false
	add_child(body)
	return body


## Straight down, so everyone can see what they are over. It grows with height to stay in sight.
func _drop_shade(index: int, actor: ToonActor) -> void:
	var shade := _shadows[index]
	shade.visible = actor != null
	if actor == null:
		return
	var at := _from_panda(actor.position)
	shade.position = _panda(at.x, at.y, (_TRAMP_Z if _over_tramp(at.x, at.y) else 0.0) + 0.3)
	shade.scale = Vector3.ONE * (1.0 + maxf(at.z, 0.0) * 0.02)


func _pattern() -> void:
	match _RIDE.like_hood():
		1000:
			_counts = [7, 4, 2, 0]
			_values = [11, 17, 23, 32]
			_sizes = [29.0, 13.0, 6.5, 3.2]
			_colors = [_RED, _GREEN, _BLUE, _YELLOW]
			_jump_size = 9.0
		5000:
			_counts = [6, 4, 2, 0]
			_values = [11, 18, 25, 34]
			_sizes = [29.0, 13.0, 6.5, 3.1]
			_colors = [_RED, _GREEN, _BLUE, _YELLOW]
			_jump_size = 8.0
		4000:
			_counts = [6, 4, 2, 0]
			_values = [12, 19, 27, 37]
			_sizes = [28.0, 12.0, 6.0, 3.0]
			_colors = [_GREEN, _BLUE, _YELLOW, _PURPLE]
			_jump_size = 8.0
		3000:
			_counts = [5, 4, 2, 0]
			_values = [12, 20, 29, 40]
			_sizes = [25.0, 12.0, 5.5, 2.5]
			_colors = [_GREEN, _BLUE, _YELLOW, _PURPLE]
			_jump_size = 7.0
		9000:
			_counts = [4, 3, 1, 0]
			_values = [12, 21, 31, 42]
			_sizes = [20.0, 10.0, 4.5, 2.0]
			_colors = [_BLUE, _YELLOW, _PURPLE, _ORANGE]
			_jump_size = 7.0
		_:
			_counts = [8, 4, 2, 0]
			_values = [10, 16, 21, 28]
			_sizes = [31.0, 15.0, 7.0, 3.5]
			_colors = [_RED, _GREEN, _BLUE, _YELLOW]
			_jump_size = 10.0


func _desert() -> void:
	_hide_floor()
	var path := "res://assets/minigames/slingshot_desert.glb"
	for row in range(-1, 5):
		var along := 300.0 * float(row)
		_place_tile(path, 0.0, along, row, 0)
		for side in [-1, 1]:
			for band in range(1, 4):
				_place_tile(path, float(side * band) * 150.0, along, row, side * band)


func _place_tile(path: String, x: float, y: float, row: int, column: int) -> void:
	var tile := _spawn(path, x, y, 0.0)
	if tile == null:
		return
	_hide_named(tile, "cloud_layer1")
	_hide_named(tile, "backdrop_layer1")
	_hide_named(tile, "mountain_set_b")
	_hide_named(tile, "mountain_c")
	var sky := _named(tile, "blue_sky_layer1")
	if sky != null:
		sky.position = Vector3(0.0, 0.0, 76.0)
		_both_sides(sky, 0)
		_sky_cards.append(sky)
	var cloud := _named(tile, "cloud_layer_alpha")
	if cloud != null:
		cloud.position = Vector3(0.0, 0.0, 63.0)
		cloud.basis = _sling_hpr(0.0, 0.0, 180.0)
		# Clouds go over the targets, for a toon looking down through them.
		if _high_clouds == null:
			_high_clouds = _cloud_paint(cloud)
			_low_clouds = _cloud_paint(cloud)
		var low := cloud.duplicate() as Node3D
		cloud.get_parent().add_child(low)
		(cloud as GeometryInstance3D).material_override = _high_clouds
		(low as GeometryInstance3D).material_override = _low_clouds
		low.position = Vector3(0.0, 0.0, 50.0)
		low.basis = _sling_hpr(0.0, 0.0, 180.0)
	var slot := absi(column)
	if slot == 3:
		_hide_named(tile, "sand_layer1")
	if slot != 2:
		return
	var which := "mountain_set_b" if column < 0 else "mountain_c"
	var mount := _named(tile, which)
	if mount == null:
		return
	mount.visible = true
	_hide_named(mount, "sand_b")
	_hide_named(mount, "sand_c")
	var height := 6.0 + float(absi(row * 3 + column) % 5)
	mount.position.x += 8.5 if column < 0 else -8.5
	var heading := 0.0
	var wide := Vector3(1.0, 1.1, height)
	if row >= 3:
		wide = Vector3(1.0, 1.5, height * 1.2)
		mount.position.x += -2.0 if column < 0 else 2.0
		heading = 310.0 if column < 0 else 50.0
		if row == 4:
			mount.visible = false
	elif row == -1:
		wide = Vector3(1.0, 1.5, height * 1.2)
		mount.position.x += 5.0 if column < 0 else -5.0
		mount.position.y += 3.0
		heading = 50.0 if column < 0 else 310.0
	if heading != 0.0:
		mount.basis = _sling_hpr(heading, 0.0, 0.0)
	mount.scale = wide


func _named(root: Node, node_name: String) -> Node3D:
	return root.find_child(node_name, true, false) as Node3D


func _hide_named(root: Node, node_name: String) -> void:
	var node := _named(root, node_name)
	if node != null:
		node.visible = false


func _cloud_paint(cloud: Node3D) -> StandardMaterial3D:
	var source := (cloud as MeshInstance3D).get_active_material(0) as StandardMaterial3D
	var paint := source.duplicate() as StandardMaterial3D if source != null else StandardMaterial3D.new()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	paint.render_priority = 5
	return paint


func _both_sides(node: Node3D, order: int) -> void:
	if not node is MeshInstance3D:
		return
	var mesh_node := node as MeshInstance3D
	var source := mesh_node.get_active_material(0) as StandardMaterial3D
	if source == null:
		return
	var paint := source.duplicate() as StandardMaterial3D
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.render_priority = order
	mesh_node.material_override = paint


func _sling_hpr(heading: float, pitch: float, roll: float) -> Basis:
	var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(heading))
	var tilt := Quaternion(Vector3(1, 0, 0), deg_to_rad(pitch))
	var twist := Quaternion(Vector3(0, 1, 0), deg_to_rad(roll))
	return Basis(turn * tilt * twist)


func _lay_targets() -> void:
	var placed: Array[Dictionary] = []
	var highest := 0
	for value in _values:
		if value > highest:
			highest = value
	var bias := 0.5
	if highest > 0:
		bias = float(highest) * 0.5 / float(highest)
	for type_index in _counts.size():
		for _copy in _counts[type_index]:
			var fill := _sizes[type_index]
			var spot := _find_spot(fill, placed, bias)
			if spot == Vector2.INF:
				continue
			placed.append({"x": spot.x, "y": spot.y, "fill": fill})
			var drawn: Array[int] = []
			var sub := _parts[type_index]
			while sub > 0:
				drawn.append(type_index + sub - 1)
				sub -= 1
			drawn.sort()
			for combined in drawn:
				var hole := _sizes[combined + 1] if drawn.has(combined + 1) else 0.0
				_ring(spot.x, spot.y, hole, _sizes[combined], _colors[combined], 0.08)
				_ring(spot.x, spot.y, _sizes[combined] - clampf(_sizes[combined] * 0.03, 0.12, 0.5), _sizes[combined], Color(1.0, 1.0, 1.0, 0.75), 0.1)
				if _HELP.marks():
					var inner := _sizes[combined + 1] if drawn.has(combined + 1) else 0.0
					var post := Node3D.new()
					add_child(post)
					post.position = _panda(spot.x, spot.y - (_sizes[combined] + inner) * 0.5 if inner > 0.0 else spot.y, 0.4)
					_HELP.crown_mark(post, str(_values[combined]), clampf((_sizes[combined] - inner) * 0.6, 2.4, 6.0), Vector3.ZERO)
				_rings.append({
					"x": spot.x,
					"y": spot.y,
					"radius": _sizes[combined],
					"value": _values[combined],
				})
	for _jump in _jump_num:
		var spot := _find_spot(_jump_size, placed, bias)
		if spot == Vector2.INF:
			continue
		placed.append({"x": spot.x, "y": spot.y, "fill": _jump_size})
		var lat := _jump_size / 6.8
		var pad := _spawn("res://assets/minigames/trampoline.glb", spot.x, spot.y, 0.05)
		if pad != null:
			pad.scale = Vector3(lat, 1.0, lat)
			var shadow := pad.find_child("tramp_shadow", true, false) as Node3D
			if shadow != null:
				shadow.visible = false
		_ring(spot.x, spot.y, 0.0, _jump_size + 0.5, Color(0.0, 0.0, 0.0, 0.25), 0.06)
		_tramps.append({"x": spot.x, "y": spot.y, "radius": _jump_size})
	var plants: PackedStringArray = ["res://assets/minigames/cactus.glb"]
	if ResourceLoader.exists("res://assets/minigames/cactus_b.glb"):
		plants.append("res://assets/minigames/cactus_b.glb")
	for _plant in 30:
		var cactus_x := shared_float(-_FIELD_W * 0.375, _FIELD_W * 0.375)
		var cactus_y := 5.0 + shared_float(0.0, 1.0) * (_FIELD_L - 5.0)
		var which := plants[shared_int(plants.size())] if plants.size() > 1 else plants[0]
		var cactus := _spawn(which, cactus_x, cactus_y, 0.0, shared_float(0.5, 1.5))
		if cactus != null:
			cactus.rotation_degrees.y = shared_float(0.0, 360.0)


func _find_spot(fill: float, placed: Array[Dictionary], bias: float) -> Vector2:
	# The original keeps looking until it finds room. The limit only stops an endless search.
	for _try in 2000:
		var x := shared_float(0.0, 1.0) * (_FIELD_W * 0.6) - _FIELD_W * 0.3
		var y := (shared_float(0.0, 1.0) * 0.6 + 0.4 * bias) * _FIELD_L
		if _clear(x, y, fill, placed):
			return Vector2(x, y)
	return Vector2.INF


func _clear(x: float, y: float, fill: float, placed: Array[Dictionary]) -> bool:
	for spot in placed:
		var dx := float(spot["x"]) - x
		var dy := float(spot["y"]) - y
		if sqrt(dx * dx + dy * dy) - (fill + float(spot["fill"])) <= 0.0:
			return false
	return true


## A flat ring on the sand, or a full circle if it has no hole.
func _ring(x: float, y: float, hole: float, radius: float, color: Color, height: float) -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for step in 73:
		var way := Vector2.from_angle(TAU * step / 72.0)
		mesh.surface_add_vertex(Vector3(way.x * hole, 0.0, way.y * hole))
		mesh.surface_add_vertex(Vector3(way.x * radius, 0.0, way.y * radius))
	mesh.surface_end()
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = mat
	add_child(ring)
	ring.position = _panda(x, y, height)
	return ring


func _pound(delta: float) -> void:
	var left := Keybinds.either("left", KEY_LEFT)
	var right := Keybinds.either("right", KEY_RIGHT)
	# Both keys in one frame count as one pound.
	var pounded := (right and _can_right) or (left and _can_left)
	_can_right = not right
	_can_left = not left
	if pounded:
		_boost()
	var slide := 0.0
	if left:
		slide -= _STEER
	if right:
		slide += _STEER
	_aim_x = clampf(_aim_x + slide * delta, -5.0, 5.0)
	_clock_left -= delta
	if _clock_left <= 0.0:
		_clock -= 1
		_clock_left = 1.0
		if _clock < 0:
			_force = true
	var since := 1000.0
	if _pressed_at >= 0.0:
		since = _age() - _pressed_at
		_ticker += delta
		if _ticker >= 0.1:
			_ticker = 0.0
			var scaled := _power * 0.05
			_power -= 1.0 + 0.2 * scaled * scaled
	if _force:
		since = 1000.0
	if _force or (_pressed_at >= 0.0 and since > 0.5):
		_launch()
		return
	_stretch = lerpf(_stretch, _power, 0.1)
	_stretch_x = lerpf(_stretch_x, _aim_x, 0.1)
	# The band is pulled one way and throws the other.
	_x = _home_x + _stretch_x
	_y = -_stretch * 0.12
	_panel.power = _bar_power
	_panel.seconds = maxi(_clock, 0)
	if _rubber != null:
		# It creaks while it is being pulled, and higher the further it goes.
		_rubber.volume_db = linear_to_db(maxf(clampf(absf(_stretch - _power) / 25.0, 0.0, 0.8), 0.001))
		_rubber.pitch_scale = 1.0 + _stretch / 120.0
	_settle(delta)


## Sits down, and stays down.
func _settle(_delta: float) -> void:
	if not _seated and _toon != null and _toon.gesture_finished():
		_toon.play_gesture("sit", 1.0, true)
		_seated = true


func _boost() -> void:
	var now := _age()
	if _pressed_at < 0.0:
		_pressed_at = now
		_ticker = 0.0
		return
	var gap := maxf(absf(now - _pressed_at), 0.01)
	_power = minf(_power + 0.6 / gap + 5.0, _MOST)
	_bar_power = _power
	_pressed_at = now


func _launch() -> void:
	_power = clampf(_bar_power, 40.0, _MOST)
	_phase = "fly"
	_speed = _power
	_side = -_aim_x * 7.0
	_vz = _speed * 0.5
	_y = 0.0
	_z = 1.0
	_x = _home_x
	_drift_x = 0.0
	_drift_y = 0.0
	_bounces = 0
	_butt = false
	_hold_chute(_me, _toon, "closed")
	_panel.pounding = false
	if _rubber != null:
		_rubber.stop()
	_toon.set_swimming(true)
	_look(Vector4(13.0, 5.0, -15.0, 0.0), 0.35)
	_sfx("target_launch")
	_panel.help = "Press down to open umbrella"


func _fly(delta: float, phase: String) -> void:
	var drag := _CHUTE if phase == "fall" else _AIR
	_speed -= _speed * drag * delta
	_side -= _side * drag * delta
	if phase == "fall" and _z > 350.0:
		_speed += -(_z - 350.0) * delta * 0.05
	_y += _speed * delta
	if _y > _MAX_Y:
		_y = _MAX_Y
	if phase == "fall" or phase == "bounce":
		if _y < 15.0:
			_y = 15.0
	_on_tramp = _tramp_here()
	var lift_mult := 0.0
	if phase == "fly" or phase == "fall":
		_x += _side * delta
	if phase == "fly":
		if _stick().y < -0.5:
			_enter_fall()
	elif phase == "fall":
		_drift_x = clampf(_drift_x, -_STEER, _STEER)
		_drift_y = clampf(_drift_y, -_STEER, _STEER)
		var move := _stick()
		_drift_x += move.x * _STEER * delta
		_drift_y += move.y * _STEER * delta
		_x += _drift_x * delta
		_y += _drift_y * delta
		lift_mult = 1.0
	elif phase == "bounce":
		_x += _drift_x * delta
		_y += _drift_y * delta
	if phase == "bounce":
		_rest(_toon, delta)
	_bump_toons()
	if absf(_x) >= _MAX_X:
		_x = clampf(_x, -_MAX_X, _MAX_X)
		_side = 0.0
	var lift := (_speed - _STALL) / _STALL * lift_mult
	if lift < 0.0:
		lift = 0.0
	var gravity := _FALL_GRAVITY if phase == "fall" else _GRAVITY
	_vz += (lift - gravity) * delta
	_z += _vz * delta
	if _wind != null:
		_wind.volume_db = linear_to_db(clampf((_speed + absf(_vz)) / 120.0 * 0.5, 0.001, 0.6))
		_wind.pitch_scale = 1.0 + absf(_vz) * 0.005
	if _z < _TRAMP_Z and _on_tramp:
		_bounce_tramp()
	elif _z < 0.1:
		_bounce_ground(phase)


func _bump_toons() -> void:
	for index in party_size():
		var peer := party_peer(index)
		var actor := _remotes.actor_for(peer) if peer != _me else null
		if actor == null or not actor.visible:
			continue
		var gap := Vector3(_x, _y, _z) - _from_panda(actor.position)
		var short := _BUMP - gap.length()
		if short > 0.0 and gap.length() > 0.001:
			gap = gap.normalized() * short
			_x += gap.x
			_y += gap.y


func _from_panda(point: Vector3) -> Vector3:
	return Vector3(point.x, -point.z, point.y)


func _bounce_tramp() -> void:
	_sfx("target_trampoline_2", clampf(absf(_vz) / 25.0, 0.15, 1.0))
	var rebound := 0.75
	if _bounces >= 1:
		rebound = 0.5
		if _phase != "bounce":
			_enter_bounce()
	_z = _TRAMP_Z
	var sign_z := 1.0 if _vz >= 0.0 else -1.0
	_vz = -(_vz * rebound - sign_z)
	_bounces += 1
	if absf(_vz) < 1.0:
		_vz = 0.0
		_enter_score()


func _bounce_ground(phase: String) -> void:
	if phase == "fly" or phase == "fall":
		if _phase != "bounce":
			_enter_bounce()
	if phase == "fly":
		_butt = true
		_toon.set_swimming(false)
		_toon.play_gesture("slip-forward", 1.0, false)
		_sfx("target_impact_grunt1", clampf(sqrt(absf(_vz) / 40.0), 0.2, 1.0))
		_sfx("target_impact_only", clampf(sqrt(absf(_vz) / 40.0), 0.2, 1.0))
	elif phase == "fall" or phase == "bounce":
		if absf(_vz) > 6.4:
			if not _butt:
				_toon.play_gesture("land", 1.0, false)
			_sfx("target_impact_only", clampf(sqrt(absf(_vz) / 40.0), 0.2, 1.0))
	_z = 0.1
	var sign_z := 1.0 if _vz >= 0.0 else -1.0
	_vz = -(_vz * 0.5 - sign_z)
	_speed *= 0.5
	_drift_x *= 0.5
	_drift_y *= 0.5
	if absf(_vz) < 1.0 and (phase == "fly" or phase == "bounce"):
		_vz = 0.0
		_enter_score()


func _tramp_here() -> bool:
	return _over_tramp(_x, _y)


func _over_tramp(x: float, y: float) -> bool:
	for pad in _tramps:
		var dx := float(pad["x"]) - x
		var dy := float(pad["y"]) - y
		var radius := float(pad["radius"])
		if dx * dx + dy * dy < radius * radius:
			return true
	return false


func _enter_pound() -> void:
	_phase = "pound"
	_power = 10.0
	_bar_power = 10.0
	_stretch = 10.0
	_stretch_x = 0.0
	_reported = false
	_aim_x = 0.0
	_speed = 0.0
	_side = 0.0
	_vz = 0.0
	_drift_x = 0.0
	_drift_y = 0.0
	_y = 0.0
	_z = 1.0
	_x = _home_x
	_can_left = true
	_can_right = true
	_pressed_at = -1.0
	_ticker = 0.0
	_clock = 10
	_clock_left = 1.0
	_force = false
	_bounces = 0
	_butt = false
	_seated = false
	_dance = ""
	if _marker != null:
		_marker.queue_free()
		_marker = null
	if _wind != null:
		_wind.volume_db = linear_to_db(0.001)
	# The camera is beside the last landing. The next round starts behind the slingshot.
	_view = Vector4(18.0, 10.0, -15.0, 0.0)
	_look(Vector4(25.0, 7.0, -15.0, 0.0), 2.5)
	_hold_chute(_me, _toon, "closed")
	if _toon != null:
		_toon.set_swimming(false)
		_toon.play_gesture("sit-start", 1.0, false)
	if _rubber != null and not _rubber.playing:
		_rubber.play()
	_panel.scoring = false
	_panel.round_number = _round
	_panel.pounding = true
	_panel.power = _bar_power
	_panel.seconds = _clock
	_panel.help = "Pound left and right arrows for power, stop to launch"


func _enter_fall() -> void:
	if _phase == "fall":
		return
	_phase = "fall"
	_speed *= 0.5
	_hold_chute(_me, _toon, "open")
	_look(Vector4(10.0, 15.0, -68.0, 0.0), 2.0)
	_toon.set_swimming(false)
	_toon.play_gesture("jump", 1.0, true)
	_flutter = _loop_sfx("target_wind_float_clothloop", 0.45)
	_sfx("target_chute")
	_panel.help = Keybinds.words("Use the arrow keys to land on target")


func _enter_bounce() -> void:
	_phase = "bounce"
	_hold_chute(_me, _toon, "none")
	_toon.set_swimming(false)
	_toon.clear_gesture()
	if _flutter != null:
		_flutter.stop()
	_panel.help = "Bouncing can knock you off target"


func _enter_score() -> void:
	if _phase == "score":
		return
	_phase = "score"
	_vz = 0.0
	_hold_chute(_me, _toon, "none")
	_look(Vector4(13.0, 1.5, 7.0, 180.0), 2.2)
	if _flutter != null:
		_flutter.stop()
	if _wind != null:
		_wind.volume_db = linear_to_db(0.001)
	_toon.set_swimming(false)
	var landed := _best_landing()
	_landed = landed
	if landed > score:
		score = landed
	tell(["score", score, landed > 1, _round])
	_panel.scoring = true
	_dance = "sad-neutral" if landed <= 1 else "victory"
	_mark(landed)
	_score_left = _SCORE_TIME
	_panel.help = ""


## A toon that landed on its behind gets up first.
func _celebrate() -> void:
	if _dance == "" or (_butt and not _toon.gesture_finished() and _score_left > _SCORE_TIME - 2.5):
		return
	_toon.play_gesture(_dance, 1.0, true)
	_sfx("target_happydance" if _dance == "victory" else "target_Lose", 0.8)
	_dance = ""


func _best_landing() -> int:
	var best := 0
	for ring in _rings:
		var dx := float(ring["x"]) - _x
		var dy := float(ring["y"]) - _y
		var radius := float(ring["radius"])
		if dx * dx + dy * dy < radius * radius and int(ring["value"]) > best:
			best = int(ring["value"])
	return best


func _mark(landed: int) -> void:
	if landed <= 1:
		return
	for ring in _rings:
		if int(ring["value"]) != landed:
			continue
		var dx := float(ring["x"]) - _x
		var dy := float(ring["y"]) - _y
		if dx * dx + dy * dy < float(ring["radius"]) * float(ring["radius"]):
			_marker = _ring(float(ring["x"]), float(ring["y"]), float(ring["radius"]) - 0.5, float(ring["radius"]) + 0.5, Color.WHITE, 0.2)
			return


## How the umbrella is held: closed, open or none.
func _hold_chute(peer: int, actor: ToonActor, how: String) -> void:
	# A rider who changed clothes has a new body, and new hands.
	if not _umbrellas.has(peer) or not is_instance_valid(_umbrellas[peer]["node"]):
		_umbrellas[peer] = _make_umbrella(_seat_of(peer))
	var open := how == "open"
	var umbrella: Dictionary = _umbrellas[peer]
	if umbrella["node"] == null:
		return
	var node := umbrella["node"] as Node3D
	(umbrella["open"] as Node3D).visible = open
	(umbrella["closed"] as Node3D).visible = how == "closed"
	var hand := _hand_of(actor)
	if hand != null and node.get_parent() != hand:
		node.reparent(hand, false)
	node.position = Vector3.ZERO
	node.basis = _chute_basis * _sling_hpr(0.0, 180.0, -25.0) if open else _chute_basis
	node.scale = Vector3.ONE * (1.5 if open else 1.0)


## A toon has a simpler body for when it is far away, with hands of its own.
func _hand_of(actor: ToonActor) -> Node3D:
	var found: Node3D = null
	for node: Node in actor.find_children("def_joint_right_hold*", "", true, false):
		var hand := node as Node3D
		if hand != null and (found == null or hand.is_visible_in_tree()):
			found = hand
			if hand.is_visible_in_tree():
				break
	return found


## It moves to the hand that shows. An open one stays over the toon, whatever the hand does.
func _raise_chute(peer: int, actor: ToonActor) -> void:
	if not _umbrellas.has(peer) or not is_instance_valid(_umbrellas[peer]["node"]):
		return
	var open := _umbrellas[peer]["open"] as Node3D
	var node := _umbrellas[peer]["node"] as Node3D
	if (open.visible or (_umbrellas[peer]["closed"] as Node3D).visible) and not node.is_visible_in_tree():
		var hand := _hand_of(actor)
		if hand != null and hand != node.get_parent():
			node.reparent(hand, false)
	if open.is_visible_in_tree():
		var sway := sin(_age() * 1.7) * 4.0
		open.global_basis = (Basis(Vector3.FORWARD, deg_to_rad(14.0 + sway)) * Basis(Vector3.RIGHT, -PI * 0.5)).scaled(open.global_basis.get_scale())


func _seat_of(peer: int) -> int:
	for index in party_size():
		if party_peer(index) == peer:
			return index
	return 0


func _make_umbrella(seat: int) -> Dictionary:
	var node := _spawn("res://assets/minigames/umbrella.glb", 0.0, 0.0, 1.0)
	if node == null:
		return {"node": null}
	_chute_basis = node.basis
	var cloth := _CLOTHS[seat % _CLOTHS.size()]
	if cloth != null:
		for part: Node in node.find_children("*", "MeshInstance3D", true, false):
			var source := (part as MeshInstance3D).get_active_material(0) as StandardMaterial3D
			if source != null:
				var paint := source.duplicate() as StandardMaterial3D
				paint.albedo_texture = cloth
				(part as MeshInstance3D).material_override = paint
	var open := node.find_child("open_umbrella", true, false) as Node3D
	var closed := node.find_child("closed_umbrella", true, false) as Node3D
	open.position = Vector3(0.1, 0.2, -0.1)
	open.basis = _sling_hpr(-90.0, 0.0, 15.0)
	closed.basis = _sling_hpr(0.0, 100.0, 35.0)
	return {"node": node, "open": open, "closed": closed}


func _put_toon() -> void:
	_toon.position = _panda(_x, _y, _z)
	_toon.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_toon.show_shadow(false)


## Sends the camera to a new place around the toon.
func _look(to: Vector4, seconds: float) -> void:
	_view_from = _view
	_view_to = to
	_view_age = 0.0
	_view_time = seconds


func _watch(delta: float) -> void:
	_view_age += delta
	var along := 1.0 if _view_time <= 0.0 else smoothstep(0.0, 1.0, clampf(_view_age / _view_time, 0.0, 1.0))
	_view = _view_from.lerp(_view_to, along)
	if _phase == "pound":
		# A hard pull would take the toon out from under the camera.
		var pulled := maxf(-_y - 6.0, 0.0)
		_aim_cam(Vector3(_home_x, -pulled, 1.0), _view)
	else:
		_aim_cam(Vector3(_x, _y, _z), _view)
	_weather()


func _aim_cam(anchor: Vector3, view: Vector4) -> void:
	var turn := deg_to_rad(view.w)
	var pitch := deg_to_rad(view.z)
	var ahead := Vector2(-sin(turn), cos(turn))
	var at := Vector3(anchor.x - ahead.x * view.x, anchor.y - ahead.y * view.x, maxf(anchor.z + view.y, 1.0))
	_camera.position = _panda(at.x, at.y, at.z)
	_camera.look_at(_panda(at.x + ahead.x * cos(pitch), at.y + ahead.y * cos(pitch), at.z + sin(pitch)), Vector3.UP)


## The clouds thin out as the camera goes through them, and the haze closes in.
func _weather() -> void:
	var high := _camera.position.y
	# A strong launch goes over the top. From up there the sky would hide every target.
	for card in _sky_cards:
		card.visible = high < card.global_position.y
	var low := minf(absf(high - _LOW_CLOUD) / _CLOUD_DEEP, 1.0)
	var mid := minf(absf(high - _HIGH_CLOUD) / _CLOUD_DEEP, 1.0)
	# From above, the targets have to show through.
	if _low_clouds != null:
		_low_clouds.albedo_color.a = low * (0.6 if high < _LOW_CLOUD else 0.28)
	if _high_clouds != null:
		_high_clouds.albedo_color.a = mid * (1.0 if high < _HIGH_CLOUD else 0.28)
	var thick := 1.0 - minf(low, mid)
	if _mist != null:
		_mist.color.a = thick * 0.3
	if _world != null:
		_world.fog_light_color = _HAZE.lerp(Color.WHITE, thick)
		_world.background_color = _world.fog_light_color
		_world.fog_depth_end = lerpf(_HAZE_FAR, _CLOUD_FAR, thick)
	if high > _LOW_CLOUD and not _in_clouds:
		_sfx("target_cloud", 0.7)
	_in_clouds = high > _LOW_CLOUD


func _add_band() -> void:
	var band := MeshInstance3D.new()
	band.name = "RubberBand%d" % _bands.size()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	band.material_override = mat
	band.mesh = ImmediateMesh.new()
	add_child(band)
	_bands.append(band)


## The band goes around the back of the toon. With nobody in it, it hangs between the posts.
func _draw_band(index: int, actor: ToonActor) -> void:
	var middle := _seat_x(index)
	var held := Vector3(middle, 10.0, 14.0)
	if actor != null:
		var at := _from_panda(actor.position)
		held = Vector3(at.x, minf(at.y - 1.75, 10.0), at.z + 1.5)
	var thick := clampf(1.0 + (held.y - 10.0) / 25.0, 0.2, 1.0)
	var tint := Color(1.0, 0.6, 0.4).lerp(Color(1.0, 0.3, 0.2), thick)
	var front := minf(held.y + 0.25, 10.0)
	var mesh := _bands[index].mesh as ImmediateMesh
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for point: Vector3 in [Vector3(middle - 5.5, 10.0, 14.45), Vector3(held.x - 0.7, front, held.z), held, Vector3(held.x + 0.7, front, held.z), Vector3(middle + 5.5, 10.0, 14.45)]:
		mesh.surface_set_color(tint.darkened(0.5))
		mesh.surface_add_vertex(_panda(point.x, point.y, point.z - thick * 0.5))
		mesh.surface_set_color(tint)
		mesh.surface_add_vertex(_panda(point.x, point.y, point.z + thick * 0.5))
	mesh.surface_end()


func _sky() -> void:
	for child in get_children():
		var world := child as WorldEnvironment
		if world == null or world.environment == null:
			continue
		_world = world.environment
		_world.background_color = _HAZE
		_world.fog_enabled = true
		_world.fog_mode = Environment.FOG_MODE_DEPTH
		_world.fog_light_color = _HAZE
		_world.fog_density = 1.0
		_world.fog_sky_affect = 0.0
		_world.fog_depth_begin = 0.1
		_world.fog_depth_end = _HAZE_FAR
		_world.fog_depth_curve = 1.0


func _line() -> float:
	return _seat_x(party_index())


func _seat_x(index: int) -> float:
	return float(index) * 14.0 - 14.0 * (float(party_size()) - 1.0) / 2.0 + 10.0


func _age() -> float:
	return Time.get_ticks_msec() / 1000.0
