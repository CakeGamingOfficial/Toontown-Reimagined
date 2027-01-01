extends "res://scenes/trolley/trolley_minigame.gd"

## Jungle Vines, from DistributedVineGame, SwingVine, and VineGameGlobals.
## Twenty vines, 30 apart. A jump leaves along the vine's normal at 64 times how
## far down the toon hangs, and gravity takes over. A missed vine is a fall, and
## the toon climbs back on where it jumped from. Spiders and bats knock it off.

const _STEP := 30.0
const _TOP := 30.0
const _START_T := 0.25
const _FELL_T := 0.1
const _CLIMB_RATE := 0.25
const _JUMP_SPEED := 64.0
const _GRAVITY := 32.0
const _JUMP_BUFFER := 0.5
const _JUMP_CLEAR := 1.5
const _LENGTH := 70.0
const _SHOW_SCORES := 4.0
## LocalPhysicsRadius against the vine's collision card, which is 0.25 thick.
const _CATCH := 1.75
const _PEST := 1.7
const _BANANA_REACH := 3.4
const _JUMP_FRAME := 128.0
const _SPIDER_SCALE := 0.2
const _BAT_SCALE := 0.15
const _BANANA_SCALE := 0.25
const _ROPE_PARTS := 18
## Where the other two wing pictures are on the sheet, from the first one.
const _WINGS: Array[Vector3] = [Vector3.ZERO, Vector3(0.0, 0.5, 0.0), Vector3(-0.5, 0.5, 0.0)]
const _VINE_TEX := preload("res://assets/minigames/hd/vine_0.png")
const _PAINT := preload("res://scenes/shticker/card_art.gd")

const _FALL_NOT := 0
const _FALL_SPIDER := 2
const _FALL_BAT := 3

## Layer 2 is only on the map strip. The jungle wall is on layer 3, off the strip.
const _MAP_LAYER := 2
const _WALL_LAYER := 4
const _MAP_HEIGHT := 0.09375
## The original's head cards are 0.025 of the screen, too small to make out.
const _HEAD_SIZE := 0.075

## The opening, from getIntroTrack. Look puzzled, back up, and leap for the first vine.
const _INTRO_THINK := 3.0
const _INTRO_WALK := 6.0
const _INTRO_RUN := 11.25
const _INTRO_LEAP := 13.75
const _INTRO_GRAB := 14.25
const _INTRO_FROM := -16.5
const _INTRO_BACK := 27.0
const _INTRO_CAMERA := -15.0

## CourseSections. Length, swing angle, swing period, spider period.
const _SECTIONS: Array = [
	[Vector4(20, 30, 4.0, 0), Vector4(19, 39, 3.1, 0), Vector4(18, 41, 4.0, 0), Vector4(19, 38, 3.2, 0), Vector4(20, 30, 6.0, 0)],
	[Vector4(20, 30, 3.0, 0), Vector4(18, 40, 4.1, 0), Vector4(19, 31, 5.1, 0), Vector4(18, 41, 4.2, 0), Vector4(20, 30, 5.0, 0)],
	[Vector4(20, 30, 3.0, 0), Vector4(15, 39, 4.1, 0), Vector4(19, 29, 5.0, 0), Vector4(16, 38, 4.2, 0), Vector4(20, 30, 5.0, 0)],
	[Vector4(20, 30, 3.0, 0), Vector4(18, 36, 4.1, 0), Vector4(19, 30, 5.0, 9), Vector4(18, 38, 4.2, 0), Vector4(20, 30, 5.0, 0)],
	[Vector4(20, 30, 3.0, 0), Vector4(18, 15, 4.1, 0), Vector4(19, 30, 5.0, 11), Vector4(18, 16, 4.2, 0), Vector4(20, 30, 5.0, 0)],
	[Vector4(20, 30, 3.0, 0), Vector4(18, 11, 4.1, 0), Vector4(15, 12, 5.0, 0), Vector4(18, 16, 4.2, 0), Vector4(20, 30, 5.0, 0)],
	[Vector4(20, 30, 3.0, 0), Vector4(15, 39, 4.1, 13), Vector4(19, 29, 5.0, 0), Vector4(16, 38, 4.2, 0), Vector4(20, 30, 5.0, 0)],
	[Vector4(20, 30, 3.0, 0), Vector4(18, 26, 4.1, 9), Vector4(19, 30, 5.0, 0), Vector4(18, 28, 4.2, 12), Vector4(20, 30, 5.0, 0)],
	[Vector4(20, 30, 3.0, 0), Vector4(15, 26, 4.1, 9), Vector4(19, 30, 5.0, 0), Vector4(15, 28, 4.2, 12), Vector4(20, 30, 5.0, 0)],
]

## Every weight in a playground is equal, so only the choices are kept.
## spiders is SpiderLimits, finish is BaseBonusOnEndVine, and each bat is the
## seconds to cross the course, the wait before it starts, and whether its first
## lap starts a quarter of the way in.
const _HOODS := {
	2000: {"sections": [0, 1, 2, 3], "spiders": 1, "finish": 4, "bats": [[60.0, 0.0, true]]},
	1000: {"sections": [1, 2, 3, 4], "spiders": 2, "finish": 5, "bats": [[60.0, 0.0, true], [30.0, 30.0, false]]},
	5000: {"sections": [2, 3, 4, 5], "spiders": 2, "finish": 6, "bats": [[60.0, 0.0, true], [15.0, 30.0, false]]},
	4000: {"sections": [3, 4, 5, 6], "spiders": 3, "finish": 7, "bats": [[60.0, 0.0, true], [10.0, 25.0, false]]},
	3000: {"sections": [4, 5, 6, 7], "spiders": 3, "finish": 8, "bats": [[60.0, 0.0, true], [30.0, 30.0, false], [30.0, 20.0, false]]},
	9000: {"sections": [4, 5, 6, 7, 8], "spiders": 4, "finish": 9, "bats": [[60.0, 0.0, true], [30.0, 30.0, false], [10.0, 20.0, false]]},
}

var _rules: Dictionary = {}
var _vines: Array[Dictionary] = []
var _bananas: Array[Dictionary] = []
var _bats: Array[Dictionary] = []
var _clock := 0.0

## The vine being held, or -1 in the air.
var _index := 0
var _reached := 0
var _t := _START_T
var _right := true
## The grip, which is what the original's physics node follows. X and Z only.
var _grip := Vector2.ZERO
var _speed := Vector2.ZERO
var _falling := _FALL_NOT
# Whether this toon has fallen at all.
var _slipped := false
var _left_vine := -1
var _left_at := Vector2.ZERO
var _left_time := 0.0
## Still against the vine it left. It has to come away before that vine can be caught again.
var _brushing := false
## The original only picks up bananas on a jump, not when something knocks the toon off its vine.
var _collecting := false
var _held_x := 0.0
var _hang_offset := Vector3(0.0, 4.0, 0.0)
var _air_offset := Vector3(0.0, 4.0, 0.0)
var _frame := 0.0
var _air_from := 0.0
var _air_age := 0.0

var _look_x := 0.0
var _look_from := 0.0
var _look_to := 0.0
var _look_age := 1.0

var _finished := false
var _paid_out := false
var _end_age := 0.0
var _end_from := Vector2.ZERO
var _landed := -1.0
## Seconds since the final scores came up, or below zero while the game is on.
var _closing := -1.0

var _intro_clock := 0.0
var _intro_said := 0
var _shadows: Array[Node3D] = []
## One score card per rider, in seat order. The local toon's is _board.
var _cards: Array[MinigameBoard] = []
var _party_points: Array[int] = [0, 0, 0, 0]
var _party_done: Array[bool] = [false, false, false, false]

var _rope_shader: Shader
var _map_view: SubViewport
var _map_picture: TextureRect
var _map_line: ColorRect
var _map_eye: Camera3D
## One card per toon, by the actor's instance id.
var _heads: Dictionary = {}


func _init() -> void:
	title = "Jungle Vines"
	instructions = "Get to the rightmost vine in time. Press Up or Down to climb the vine.  Press Left or Right to change facing and jump.  The lower you are on the vine, the faster you jump off.  Collect the bananas if you can, but avoid the bats and spiders.  Get there without falling for a Perfect bonus!"
	if party_size() > 1:
		instructions += "  If everyone makes it, the whole group gets a bonus!"
	duration = _LENGTH


func _build() -> void:
	_rules = _HOODS.get(_RIDE.like_hood(), _HOODS[2000])
	var wall := _show("res://assets/minigames/vine_background.glb")
	if wall != null:
		_set_layers(wall, _WALL_LAYER)
	# The picture was cut for a square screen. A mirrored copy past each end
	# fills a wide one without a seam.
	for edge: float in [-50.0, 639.8]:
		var more := _show("res://assets/minigames/vine_background.glb")
		if more != null:
			more.scale.x = -1.0
			more.position.x = edge * 2.0
			_set_layers(more, _WALL_LAYER)
	_lay_course()
	var start := _spawn("res://assets/minigames/vine_start.glb", -16.0, 0.0, 15.0)
	if start != null:
		start.scale = Vector3(1.0, 0.75, 1.0)
	var end := _spawn("res://assets/minigames/vine_end.glb", _vine_x(_vines.size() - 1) + 20.0, 0.0, 15.0)
	if end != null:
		end.scale = Vector3(1.0, 0.75, 1.0)
	for index in _vines.size() - 1:
		var spot := Vector2(_vine_x(index) + 15.0, float(shared_range(10, 24)))
		var bunch := _card("res://assets/minigames/bananas.glb", _BANANA_SCALE)
		if bunch != null:
			bunch.position = _panda(spot.x, 0.0, spot.y)
		_bananas.append({"node": bunch, "at": spot, "gone": false, "paid": false})
	_make_bats()
	_make_toon(Vector3.ZERO)
	_hang_offset = _hand_offset(86.0)
	_air_offset = _hand_offset(74.0)
	# base.camLens is 52 degrees across a 4:3 window.
	_camera.fov = 40.2
	_camera.cull_mask = 0xFFFFF & ~_MAP_LAYER
	_look_x = _focus(0)
	_look_to = _look_x
	_make_map()
	(_map_picture.get_parent() as CanvasLayer).visible = false
	for shadow in _toon.find_children("drop_shadow", "", true, false):
		if shadow is Node3D:
			_shadows.append(shadow as Node3D)
	_place_camera()
	show_board("avatar")
	_make_cards()
	_run_intro(0.0)


func _process(delta: float) -> void:
	super._process(delta)
	if not playing and not _over:
		_run_intro(delta)
		_note_rider(delta)


func begin() -> void:
	_show_shadow(false)
	_look_x = _focus(0)
	_look_to = _look_x
	_toon.release_pose()
	_swing_vines()
	_hold_vine(0.0)
	_place_camera()
	(_map_picture.get_parent() as CanvasLayer).visible = true
	super.begin()
	for card in _cards:
		card.visible = true
	_loop_sfx("MG_sfx_vine_game_bat_flying_lp", 0.2)


func _play(delta: float) -> void:
	if _closing >= 0.0:
		_close(delta)
		return
	_clock += delta
	_swing_vines()
	_fly_bats()
	if _finished:
		_celebrate(delta)
	elif _index >= 0:
		_steer(delta)
	if not _finished:
		if _index >= 0:
			_hold_vine(delta)
		else:
			_drift(delta)
		_check_pests()
	_move_camera(delta)
	_place_heads()


## The clock ran out. awardPartialBeans gives a bean for every five vines.
func _end() -> void:
	if _closing < 0.0:
		if not _finished and not _paid_out:
			_paid_out = true
			tell(["partial", int(float(_reached) / 5.0)])
		_show_scores()
		return
	super._end()


## enterShowScores. The cards grow in the middle of the screen for four seconds.
func _show_scores() -> void:
	_closing = 0.0
	_hold_clock = true
	duration = maxf(duration, 0.001)
	_clock_face.visible = false
	# The name tags would sit on top of the big cards.
	if _tags != null and _tags.layer != null:
		_tags.layer.visible = false
	var spots: Array = [
		[Vector2(0.0, -0.05)],
		[Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
		[Vector2(0.0, 0.6), Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
		[Vector2(-0.5, 0.6), Vector2(0.5, 0.6), Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
	][_cards.size() - 1]
	for index in _cards.size():
		_cards[index].present(spots[index], 0.5)


func _close(delta: float) -> void:
	_closing += delta
	if _finished:
		_celebrate(delta)
	if _closing >= _SHOW_SCORES:
		super._end()


# --- the opening ----------------------------------------------------------


## This plays behind the rules. Starting early skips straight to the first vine.
func _run_intro(delta: float) -> void:
	# The first frame after loading can be long. Do not skip ahead because of it.
	_intro_clock += minf(delta, 0.1)
	var now := _intro_clock
	var ground := 15.0
	# Riders stand a little apart, so a party is not one stacked toon.
	var lane := lineup_x(2.0)
	_rest_vines()
	if now < _INTRO_WALK:
		_toon.rotation_degrees.y = -90.0
		_toon.position = _panda(_INTRO_FROM, lane, ground)
		if now < _INTRO_THINK:
			_toon.pose_action("confused", minf(now, _toon.action_length("confused")))
			if now >= 0.5:
				_say(1, "exclaim")
		else:
			_toon.pose_action("think", minf(now - _INTRO_THINK, _toon.action_length("think")))
			_say(2, "question")
	elif now < _INTRO_RUN:
		var u := (now - _INTRO_WALK) / (_INTRO_RUN - _INTRO_WALK)
		_toon.rotation_degrees.y = 90.0
		_toon.position = _panda(_INTRO_FROM - _INTRO_BACK * u, lane, ground)
		_stroll(_INTRO_BACK / (_INTRO_RUN - _INTRO_WALK), delta)
	elif now < _INTRO_LEAP:
		var u := (now - _INTRO_RUN) / (_INTRO_LEAP - _INTRO_RUN)
		_toon.rotation_degrees.y = -90.0
		_toon.position = _panda(_INTRO_FROM - _INTRO_BACK * (1.0 - u), lane, ground)
		_stroll(_INTRO_BACK / (_INTRO_LEAP - _INTRO_RUN), delta)
	else:
		_show_shadow(false)
		_say(3, "howl")
		_toon.rotation_degrees.y = -90.0
		var grip := _rope_point(0, _START_T)
		var hang := _panda(grip.x, 0.0, grip.y) - _toon.basis * _hang_offset
		var u := clampf((now - _INTRO_LEAP) / (_INTRO_GRAB - _INTRO_LEAP), 0.0, 1.0)
		_toon.position = _panda(_INTRO_FROM, lane, ground).lerp(hang, u)
		_frame = _JUMP_FRAME
		if u >= 1.0:
			if _intro_said < 4:
				_intro_said = 4
				_sfx("MG_sfx_vine_game_catch")
			# Twice the usual speed, through the end of the clip and on to hanging still.
			_frame = _JUMP_FRAME + (now - _INTRO_GRAB) * 48.0
			if _frame > 143.0:
				_frame = minf(_frame - 143.0, 86.0)
		_toon.pose_action("swing", _frame / 24.0)
	_look_x = lerpf(_INTRO_CAMERA, _focus(0), clampf((now - _INTRO_GRAB) / 2.0, 0.0, 1.0))
	_look_to = _look_x
	_place_camera()
	_place_heads()


func _stroll(speed: float, delta: float) -> void:
	_toon.release_pose()
	_toon.set_locomotion(speed, false, false, delta)


## The vines hang straight until the game starts.
func _rest_vines() -> void:
	for index in _vines.size():
		var vine := _vines[index]
		vine["angle"] = 0.0
		(vine["skin"] as ShaderMaterial).set_shader_parameter("lean", 0.0)
		var spider := vine["spider"] as Node3D
		if spider != null:
			spider.position = _panda(_vine_x(index), -0.5, _TOP)


func _show_shadow(on: bool) -> void:
	for shadow in _shadows:
		if is_instance_valid(shadow):
			shadow.visible = on


## Each line is said once, in the toon's own voice.
func _say(step: int, line: String) -> void:
	if _intro_said >= step:
		return
	_intro_said = step
	var animal := String(ToonSpeech._ANIMAL.get(_toon.species(), ""))
	var path := "res://assets/audio/dial/AV_%s_%s.mp3" % [animal, line]
	if animal == "" or not ResourceLoader.exists(path):
		return
	var player := ToonAudio.effect_player()
	player.stream = load(path) as AudioStream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


# --- the course -----------------------------------------------------------


## setupVineSections. Four sections of five, and the spiders cannot go past the limit.
func _lay_course() -> void:
	var limit := int(_rules["spiders"])
	var used := 0
	for _part in 4:
		var open: Array[int] = []
		for section in _rules["sections"]:
			if used + _spiders_in(int(section)) <= limit:
				open.append(int(section))
		if open.is_empty():
			open.append(0)
		var chosen := open[shared_int(open.size())]
		used += _spiders_in(chosen)
		for info in _SECTIONS[chosen]:
			_vines.append(_make_vine(_vines.size(), info))


func _spiders_in(section: int) -> int:
	var count := 0
	for info in _SECTIONS[section]:
		if (info as Vector4).w > 0.0:
			count += 1
	return count


func _vine_x(index: int) -> float:
	return float(index) * _STEP


func _make_vine(index: int, info: Vector4) -> Dictionary:
	var anchor := Node3D.new()
	add_child(anchor)
	anchor.position = _panda(_vine_x(index), 0.0, _TOP)
	var canopy := MeshInstance3D.new()
	var card := QuadMesh.new()
	card.size = Vector2(1.0, 8.1)
	canopy.mesh = card
	canopy.material_override = _rope_material(0.0, 1.0)
	canopy.position = Vector3(0.0, 3.95, 0.0)
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(canopy)
	var rope := MeshInstance3D.new()
	rope.mesh = _rope_strip()
	var skin := _rope_material(info.x, info.x * 0.15)
	rope.material_override = skin
	rope.custom_aabb = AABB(Vector3(-info.x, -info.x - 1.0, -1.0), Vector3(info.x * 2.0, info.x + 2.0, 2.0))
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	anchor.add_child(rope)
	var spider: Node3D = null
	if info.w > 0.0:
		spider = _card("res://assets/minigames/spider.glb", _SPIDER_SCALE, 0.75)
	return {
		"length": info.x,
		"swing": info.y,
		"period": info.z,
		"skin": skin,
		"angle": 0.0,
		"half": 0.0,
		"forward": true,
		"spider": spider,
		"spider_period": info.w,
		"spider_at": Vector2(-1000.0, 0.0),
	}


func _swing_vines() -> void:
	for index in _vines.size():
		var vine := _vines[index]
		var half := float(vine["period"]) * 0.5
		var phase := fposmod(_clock, half * 2.0)
		var forward := phase < half
		var u := _ease(phase / half if forward else phase / half - 1.0)
		var base := deg_to_rad(float(vine["swing"]))
		vine["half"] = u
		vine["forward"] = forward
		vine["angle"] = lerpf(-base, base, u) if forward else lerpf(base, -base, u)
		(vine["skin"] as ShaderMaterial).set_shader_parameter("lean", vine["angle"])
		var spider := vine["spider"] as Node3D
		if spider == null:
			continue
		var crawl := float(vine["spider_period"]) * 0.5
		var step := fposmod(_clock, crawl * 2.0)
		var down := step < crawl
		var along := _ease(step / crawl) if down else 1.0 - _ease(step / crawl - 1.0)
		var at := _rope_point(index, along)
		vine["spider_at"] = at
		spider.position = _panda(at.x, -0.5, at.y)
		var way := _rope_way(index, along)
		spider.rotation.z = atan2(way.x, -way.y) + (0.0 if down else PI)


func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


## The rope is a cubic through four links. The first link never moves, the next
## swings two thirds as far, and the last one carries the full angle.
func _links(index: int) -> Array[Vector2]:
	var vine := _vines[index]
	var length := float(vine["length"])
	var angle := float(vine["angle"])
	var soft := angle * 2.0 / 3.0
	return [
		Vector2.ZERO,
		Vector2(0.0, -length / 3.0),
		Vector2(sin(soft), -cos(soft)) * length * 2.0 / 3.0,
		Vector2(sin(angle), -cos(angle)) * length,
	]


func _rope_point(index: int, t: float) -> Vector2:
	var link := _links(index)
	return Vector2(_vine_x(index), _TOP) + link[0].bezier_interpolate(link[1], link[2], link[3], t)


func _rope_way(index: int, t: float) -> Vector2:
	var link := _links(index)
	return link[0].bezier_derivative(link[1], link[2], link[3], t).normalized()


# --- bats -----------------------------------------------------------------


func _make_bats() -> void:
	var from := _STEP * float(_vines.size())
	for row in _rules["bats"]:
		var cross := float(row[0])
		var laps: Array[Dictionary] = []
		var at := float(row[1])
		var first := true
		while at < _LENGTH + float(row[1]):
			var part := 0.25 if first and bool(row[2]) else 1.0
			laps.append({"start": at, "span": cross * part, "from": from * part, "high": float(shared_range(10, 27))})
			at += cross * part
			first = false
		var node := _card("res://assets/minigames/bat.glb", _BAT_SCALE, 0.55)
		var skins: Array[StandardMaterial3D] = []
		if node != null:
			node.visible = false
			skins = _wing_skins(node)
		_bats.append({"node": node, "laps": laps, "lap": -1, "at": Vector2(-1000.0, 0.0), "warned": false, "skins": skins})


## Each bat gets its own skin, so it can turn to the next wing picture by itself.
func _wing_skins(node: Node) -> Array[StandardMaterial3D]:
	var skins: Array[StandardMaterial3D] = []
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var skin := mesh.get_active_material(0) as StandardMaterial3D
		if skin == null:
			continue
		skin = skin.duplicate() as StandardMaterial3D
		mesh.material_override = skin
		skins.append(skin)
	return skins


func _fly_bats() -> void:
	for bat in _bats:
		var laps: Array[Dictionary] = bat["laps"]
		var lap := int(bat["lap"])
		while lap + 1 < laps.size() and _clock >= float(laps[lap + 1]["start"]):
			lap += 1
			bat["warned"] = false
		bat["lap"] = lap
		if lap < 0:
			continue
		var row := laps[lap]
		var u := clampf((_clock - float(row["start"])) / float(row["span"]), 0.0, 1.0)
		var at := Vector2(lerpf(float(row["from"]), -_STEP, u), float(row["high"]))
		bat["at"] = at
		var node := bat["node"] as Node3D
		if node != null:
			node.visible = true
			node.position = _panda(at.x, 0.0, at.y)
			# Three wing pictures at 12 a second. They share one sheet with the banana.
			var wing := _WINGS[int(_clock * 12.0) % _WINGS.size()]
			for skin: StandardMaterial3D in bat["skins"]:
				skin.uv1_offset = wing
		if not bool(bat["warned"]) and at.x > _grip.x and at.distance_to(_grip) < 35.0:
			bat["warned"] = true
			_sfx("MG_sfx_vine_game_bat_shriek_3")


# --- the toon -------------------------------------------------------------


func _steer(delta: float) -> void:
	var last := _vines.size() - 1
	var move := _stick()
	var pressed := move.x if move.x != _held_x else 0.0
	_held_x = move.x
	if _index == last:
		return
	_t = clampf(_t - move.y * _CLIMB_RATE * delta, 0.0, 1.0)
	if pressed == 0.0:
		return
	var right := pressed > 0.0
	if not right and _index == 0:
		return
	# The first press the other way only turns around.
	if right != _right:
		_right = right
		if _index > 0:
			_glide_to(_focus(_index))
		return
	_jump()


func _jump() -> void:
	var way := _rope_way(_index, _t)
	var push := Vector2(-way.y, way.x)
	if not _right:
		push = -push
	_leave_vine(push * _JUMP_SPEED * _t, _FALL_NOT)
	_collecting = true
	_sfx("MG_sfx_vine_game_jump")


func _leave_vine(speed: Vector2, falling: int) -> void:
	_grip = _rope_point(_index, _t)
	_left_vine = _index
	_left_at = _grip
	_left_time = _clock
	_air_from = _frame
	_air_age = 0.0
	_index = -1
	_brushing = true
	_collecting = false
	_speed = speed
	_falling = falling
	_look_age = 1.0


## Small steps, so a fast toon cannot pass through a vine between frames.
func _drift(delta: float) -> void:
	_air_age += delta
	var left := delta
	while left > 0.0 and _index < 0:
		var step := minf(left, 1.0 / 240.0)
		left -= step
		_speed.y -= _GRAVITY * step
		_grip += _speed * step
		if _falling != _FALL_SPIDER and _falling != _FALL_BAT:
			_try_catch()
		if _index < 0 and _grip.y < 0.0:
			_climb_back()
	if _index >= 0:
		_hold_vine(0.0)
		return
	# createJumpingTransitionIval. A quarter second into the leaping pose.
	var u := clampf(_air_age / 0.25, 0.0, 1.0)
	if _air_from > 35.0:
		_frame = lerpf(_air_from, _JUMP_FRAME, u)
	else:
		_frame = fposmod(lerpf(_air_from + 144.0, _JUMP_FRAME, u), 144.0)
	_seat_toon(_air_offset)
	if _collecting:
		_grab_bananas()


func _try_catch() -> void:
	for index in range(maxi(_left_vine - 1, 0), mini(_left_vine + 2, _vines.size())):
		var found := Vector2(0.0, INF)
		if absf(_grip.x - _vine_x(index)) <= float(_vines[index]["length"]) + _CATCH:
			found = _nearest(index)
		var touching := found.y <= _CATCH
		if index == _left_vine:
			var fresh := touching and not _brushing
			_brushing = touching
			if not fresh or _clock - _left_time < _JUMP_BUFFER or _rope_point(index, found.x).distance_to(_left_at) < _JUMP_CLEAR:
				continue
		if not touching:
			continue
		_catch(index, found.x, true)
		return


## X is how far down the vine, Y is how far away it is. Above the anchor the vine
## hangs straight, and a toon that lands there holds the very top.
func _nearest(index: int) -> Vector2:
	if _grip.y >= _TOP:
		return Vector2(0.0, absf(_grip.x - _vine_x(index)))
	var best := Vector2(0.0, 10000.0)
	var before := _rope_point(index, 0.0)
	for part in range(1, 13):
		var after := _rope_point(index, float(part) / 12.0)
		var close := Geometry2D.get_closest_point_to_segment(_grip, before, after)
		var gap := close.distance_to(_grip)
		if gap < best.y:
			var along := before.distance_to(close) / maxf(before.distance_to(after), 0.001)
			best = Vector2((float(part - 1) + along) / 12.0, gap)
		before = after
	return best


func _catch(index: int, t: float, caught: bool) -> void:
	_index = index
	_t = clampf(t, 0.0, 1.0)
	_falling = _FALL_NOT
	_left_vine = -1
	_reached = index
	_held_x = _stick().x
	if caught:
		_sfx("MG_sfx_vine_game_catch")
		_glide_to(_focus(index))
	else:
		_look_x = _focus(index)
		_look_to = _look_x
		_look_age = 1.0
	if index == _vines.size() - 1:
		_finish()


## A spider also sends the toon back one vine, since it is still on that one.
func _climb_back() -> void:
	_slipped = true
	_sfx("MG_sfx_vine_game_fall")
	var index := _left_vine
	if _falling == _FALL_SPIDER and index >= 0 and _vines[index]["spider"] != null:
		index -= 1
	_catch(maxi(index, 0), _FELL_T, false)


func _hold_vine(_delta: float) -> void:
	_grip = _rope_point(_index, _t)
	_frame = _swing_frame(_vines[_index])
	_seat_toon(_hang_offset)


func _seat_toon(offset: Vector3) -> void:
	_toon.rotation_degrees.y = -90.0 if _right else 90.0
	_toon.position = _panda(_grip.x, 0.0, _grip.y) - _toon.basis * offset
	_toon.pose_action("swing", _frame / 24.0)


## calcToonOffset. Where the left hand is while the toon hangs. The toon keeps
## its own tilt, since its model stands along Z.
func _hand_offset(frame: float) -> Vector3:
	_toon.position = Vector3.ZERO
	_toon.pose_action("swing", frame / 24.0)
	for part in ["def_joint_left_hold", "def_left_wrist", "def_joint_right_hold"]:
		var hand := _toon.find_child(part, true, false) as Node3D
		if hand != null:
			return _toon.global_transform.affine_inverse() * hand.global_position
	return Vector3(0.0, 4.0, 0.0)


## setupSwingAnim. A wide swing uses the whole clip, and near the top only the legs sway.
func _swing_frame(vine: Dictionary) -> float:
	var lean := _t * float(vine["swing"])
	var u := float(vine["half"])
	var with_vine := bool(vine["forward"]) == _right
	if lean > 10.0:
		if with_vine:
			return 108.0 + u * 72.0 if u < 0.5 else (u - 0.5) * 70.0
		return lerpf(35.0, 107.0, u)
	if lean > 2.0:
		if with_vine:
			return lerpf(5.0, 0.0, u * 4.0) if u < 0.25 else lerpf(0.0, 15.0, (u - 0.25) / 0.75)
		return lerpf(15.0, 20.0, u * 4.0) if u < 0.25 else lerpf(20.0, 5.0, (u - 0.25) / 0.75)
	return lerpf(88.0, 84.0, u * 2.0) if u < 0.5 else lerpf(84.0, 88.0, u * 2.0 - 1.0)


# --- bananas, spiders, and bats -------------------------------------------


func _grab_bananas() -> void:
	var chest := _body(1.7)
	for index in _bananas.size():
		var bunch := _bananas[index]
		if bool(bunch["gone"]) or chest.distance_to(bunch["at"]) > _BANANA_REACH:
			continue
		_take_banana(index)
		_sfx("MG_sfx_vine_game_bananas")
		tell(["banana", index])


func _take_banana(index: int) -> void:
	_bananas[index]["gone"] = true
	var node := _bananas[index]["node"] as Node3D
	if node != null:
		node.visible = false


## What the riders scored, in one order for everyone. A banana two toons reached goes to the first.
func _heard(peer: int, note: Array) -> void:
	var seat := _seat_of(peer)
	if seat < 0:
		return
	var points := int(note[1])
	match String(note[0]):
		"banana":
			if points < 0 or points >= _bananas.size() or bool(_bananas[points]["paid"]):
				return
			_bananas[points]["paid"] = true
			_take_banana(points)
			points = 1
		"done":
			_party_done[seat] = true
			_helped.append(peer)
			if bool(note[2]):
				_flawless.append(peer)
	_party_points[seat] += points
	if seat == party_index():
		score = _party_points[seat]
	else:
		_cards[seat].sync(_party_points[seat])


func _seat_of(peer: int) -> int:
	for index in party_size():
		if party_peer(index) == peer:
			return index
	return -1


## allAtEndVine. A rider who left the game is not waited for.
func _all_finished() -> bool:
	for peer in riders_left():
		var seat := _seat_of(peer)
		if seat >= 0 and not _party_done[seat]:
			return false
	return true


## Everyone's score card, right to left from the clock.
func _make_cards() -> void:
	var count := party_size()
	for index in count:
		var card := _board
		if index != party_index():
			card = MinigameBoard.new()
			var rider: Dictionary = _RIDE.riders[index] if index < _RIDE.riders.size() else {}
			var look: Variant = rider.get("style", {})
			if look is Dictionary and not (look as Dictionary).is_empty():
				card.who = ToonStyle.from_dict(look)
			card.who_name = party_name(index)
			var state := ToonNet.latest("toon:%d" % party_peer(index))
			card.who_laff = Vector2i(int(state.get("hp", 15)), int(state.get("max_hp", 15)))
			_board.get_parent().add_child(card)
			card.visible = false
			card.open("avatar")
		card.move_to(Vector2(0.75 - 0.4 * float(count - 1 - index), 0.85))
		_cards.append(card)


func _check_pests() -> void:
	if _finished or _falling == _FALL_SPIDER or _falling == _FALL_BAT:
		return
	for vine in _vines:
		if vine["spider"] != null and _touches(vine["spider_at"]):
			_sfx("MG_sfx_vine_game_spider_hit")
			_knock_off(_FALL_SPIDER)
			return
	for bat in _bats:
		if int(bat["lap"]) >= 0 and _touches(bat["at"]):
			_sfx("MG_sfx_vine_game_bat_hit" if _index >= 0 else "MG_sfx_vine_game_bat_hit_midair")
			_knock_off(_FALL_BAT)
			return


func _knock_off(why: int) -> void:
	if _index >= 0:
		_leave_vine(Vector2(0.0, -0.1), why)
		return
	_speed = Vector2(0.0, -0.1)
	_falling = why


## The legs, torso, head, and hands each have their own bubble.
func _touches(at: Vector2) -> bool:
	if at.distance_to(_grip) < _PEST + 0.47:
		return true
	if at.distance_to(_body(0.7)) < _PEST + 0.7:
		return true
	if at.distance_to(_body(1.7)) < _PEST + 1.4:
		return true
	return at.distance_to(_body(3.0)) < _PEST + 0.7


func _body(high: float) -> Vector2:
	return Vector2(_toon.position.x, _toon.position.y + high)


# --- the finish -----------------------------------------------------------


func _finish() -> void:
	_finished = true
	tell(["done", int(float(_rules["finish"]) + 0.4 * maxf(duration, 0.0)), not _slipped])


## setupEndingTrack. Half a second on the last vine, a hop to the ledge, and a cheer.
func _celebrate(delta: float) -> void:
	_end_age += delta
	if _end_age < 0.5:
		_hold_vine(delta)
		_end_from = Vector2(_toon.position.x, _toon.position.y)
	else:
		var ledge := Vector2(_vine_x(_vines.size() - 1) + 20.0 + float(party_index()) * 2.0, 15.0)
		_toon.rotation_degrees.y = -90.0
		if _landed < 0.0:
			var t := _end_age - 0.5
			var rise := ledge.y + 6.0 - _end_from.y + _GRAVITY * 0.5
			var at := Vector2(
				_end_from.x + (ledge.x - _end_from.x) * t,
				_end_from.y + rise * t - _GRAVITY * 0.5 * t * t
			)
			if t > 0.5 and at.y <= ledge.y:
				at.y = ledge.y
				_landed = 0.0
				_sfx("MG_sfx_vine_game_finish")
			_toon.position = _panda(at.x, 0.0, at.y)
			_toon.pose_action("jump", 0.4)
			if _landed >= 0.0:
				_show_shadow(true)
		else:
			_landed += delta
			_toon.pose_action("victory", fposmod(_landed, maxf(_toon.action_length("victory"), 0.1)))
	if _closing < 0.0 and _all_finished():
		_show_scores()


# --- the camera and the map strip -----------------------------------------


## getFocusCameraPos. Two vines are in view, and the one being held is off center.
func _focus(index: int) -> float:
	if index == 0:
		return _STEP * 0.5 - 5.0
	if index == _vines.size() - 1:
		return _vine_x(index) + _STEP * 0.5 + 5.0
	return _vine_x(index) + (_STEP * 0.5 - 5.0 if _right else 5.0 - _STEP * 0.5)


func _glide_to(x: float) -> void:
	_look_from = _look_x
	_look_to = x
	_look_age = 0.0


func _move_camera(delta: float) -> void:
	if _index < 0:
		var low := _vine_x(maxi(_left_vine - 1, 0))
		var high := _vine_x(mini(_left_vine + 1, _vines.size() - 1))
		var want := clampf(_grip.x, low, high)
		_look_x = lerpf(_look_x, want, 1.0 - exp(-8.0 * delta))
	elif _look_age < 0.5:
		_look_age += delta
		_look_x = lerpf(_look_from, _look_to, clampf(_look_age / 0.5, 0.0, 1.0))
	_place_camera()


func _place_camera() -> void:
	_aim(_look_x, -53.0, 17.3, _look_x, 0.0, 17.3)


## createRadar. The whole course along the bottom of the screen.
func _make_map() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 18
	add_child(layer)
	_map_view = SubViewport.new()
	_map_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_map_view.msaa_3d = Viewport.MSAA_4X
	layer.add_child(_map_view)
	var eye := Camera3D.new()
	eye.keep_aspect = Camera3D.KEEP_WIDTH
	eye.fov = 40.0
	eye.near = 1.0
	eye.far = 1300.0
	eye.cull_mask = 1 | _MAP_LAYER
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.85, 0.95, 0.95)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	eye.environment = env
	_map_view.add_child(eye)
	_map_eye = eye
	eye.position = _panda(300.0, -850.0, 16.3)
	eye.current = true
	_map_picture = TextureRect.new()
	_map_picture.texture = _map_view.get_texture()
	_map_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_map_picture)
	_map_line = ColorRect.new()
	_map_line.color = Color(0.16, 0.53, 0.9)
	_map_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_map_line)
	_lay_map()
	get_viewport().size_changed.connect(_lay_map)


func _lay_map() -> void:
	if _map_picture == null:
		return
	var view := get_viewport().get_visible_rect().size
	var high := view.y * _MAP_HEIGHT
	# As many pixels as the strip really covers, or a big window blurs it.
	var grown := get_viewport().get_final_transform().get_scale()
	_map_view.size = Vector2i(maxi(int(view.x * grown.x), 2), maxi(int(high * grown.y), 2))
	_map_picture.position = Vector2(0.0, view.y - high)
	_map_picture.size = Vector2(view.x, high)
	_map_line.position = Vector2(0.0, view.y - high - view.y * 0.004)
	_map_line.size = Vector2(view.x, view.y * 0.008)


## updateRadar. A small card with each toon's own head follows them along the map.
func _place_heads() -> void:
	var riders: Array[ToonActor] = [_toon]
	riders.append_array(other_toons())
	for key in _heads:
		(_heads[key] as Control).visible = false
	for index in range(1, riders.size()):
		_ground_shadow(riders[index])
	var view := get_viewport().get_visible_rect().size
	var strip := Rect2(_map_picture.position, _map_picture.size)
	var side := view.y * _HEAD_SIZE
	# The local toon is placed last, so its card is on top.
	for index in range(riders.size() - 1, -1, -1):
		var key := riders[index].get_instance_id()
		if not _heads.has(key):
			var style := riders[index].get("_style") as ToonStyle
			if style == null:
				continue
			_heads[key] = _head_card(style)
		var card := _heads[key] as Control
		var spot := _map_eye.unproject_position(riders[index].position + Vector3(0.0, 2.0, 0.0))
		var at := strip.position + spot / Vector2(_map_view.size) * strip.size
		at.x = clampf(at.x, side * 0.6, view.x - side * 0.6)
		at.y = clampf(at.y, strip.position.y + side * 0.6, view.y - side * 0.6)
		card.size = Vector2(side, side)
		card.position = at - card.size * 0.5
		card.z_index = 1 if index == 0 else 0
		card.visible = true


## Another rider has a shadow only while standing on one of the two ledges.
func _ground_shadow(rider: ToonActor) -> void:
	if not rider.has_meta("vine_shadow"):
		rider.set_meta("vine_shadow", rider.find_child("drop_shadow", true, false))
	var shadow: Variant = rider.get_meta("vine_shadow")
	if is_instance_valid(shadow) and shadow is Node3D:
		(shadow as Node3D).visible = absf(rider.position.y - 15.0) < 0.3


## VineHeadFrame. The dialog card with the toon's head on it. The head never
## changes, so its picture is only drawn once.
func _head_card(style: ToonStyle) -> Control:
	var card := Control.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_picture.get_parent().add_child(card)
	var tint: Color = ToonStyle.fur_color(style.head_color)
	if tint.s < 0.15:
		tint = Color(0.45, 0.55, 0.75)
	card.draw.connect(func() -> void: _PAINT.medal(card, card.size * 0.5, card.size.x * 0.5, Color(tint, 1.0).lightened(0.35)))
	var view := SubViewport.new()
	view.size = Vector2i(128, 128)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	card.add_child(view)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	world.environment = env
	view.add_child(world)
	var portrait := ToonActor.new()
	portrait.load_extra_clips = false
	portrait.footsteps = false
	view.add_child(portrait)
	portrait.show_style(style)
	portrait.process_mode = Node.PROCESS_MODE_DISABLED
	var box := _keep_head(portrait, portrait.find_child("def_head", true, false))
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = maxf(maxf(box.size.x, box.size.y), 0.5) * 1.05
	view.add_child(eye)
	eye.global_position = box.get_center() + Vector3(0.0, 0.0, 10.0)
	eye.current = true
	var face := TextureRect.new()
	face.texture = view.get_texture()
	card.add_child(face)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_SCALE
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.anchor_left = 0.08
	face.anchor_top = 0.08
	face.anchor_right = 0.92
	face.anchor_bottom = 0.92
	return card


## Hides everything below the neck, and reports how big the head is.
func _keep_head(node: Node, neck: Node) -> AABB:
	var box := AABB()
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if neck != null and not neck.is_ancestor_of(mesh):
			mesh.visible = false
		elif mesh.is_visible_in_tree():
			box = mesh.global_transform * mesh.get_aabb()
	for child in node.get_children():
		var inner := _keep_head(child, neck)
		if inner.size != Vector3.ZERO:
			box = inner if box.size == Vector3.ZERO else box.merge(inner)
	return box


# --- pictures -------------------------------------------------------------


## A flat picture. map_scale adds a bigger copy that only the map strip shows.
func _card(path: String, card_scale: float, map_scale: float = 0.0) -> Node3D:
	var model := _prop(path)
	if model == null:
		return null
	var holder := Node3D.new()
	add_child(holder)
	holder.add_child(model)
	model.scale *= card_scale
	if map_scale > 0.0:
		var icon := _prop(path)
		holder.add_child(icon)
		icon.scale *= map_scale
		_set_layers(icon, _MAP_LAYER)
	return holder


func _set_layers(node: Node, layers: int) -> void:
	if node is VisualInstance3D:
		(node as VisualInstance3D).layers = layers
	for child in node.get_children():
		_set_layers(child, layers)


## A strip from the anchor to the tip. The shader bends it, so a swing moves no geometry.
func _rope_strip() -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for part in _ROPE_PARTS + 1:
		var along := float(part) / float(_ROPE_PARTS)
		for side in [0.0, 1.0]:
			points.append(Vector3(side - 0.5, -along, 0.0))
			uvs.append(Vector2(side, along))
		if part < _ROPE_PARTS:
			var at := part * 2
			order.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _rope_material(length: float, tiles: float) -> ShaderMaterial:
	if _rope_shader == null:
		_rope_shader = Shader.new()
		_rope_shader.code = "\n".join([
			"shader_type spatial;",
			"render_mode unshaded, cull_disabled, blend_mix, depth_prepass_alpha;",
			"uniform sampler2D albedo : source_color, repeat_enable;",
			"uniform float tiles = 1.0;",
			"uniform float len = 0.0;",
			"uniform float lean = 0.0;",
			"void vertex() {",
			"	if (len > 0.0) {",
			"		float t = UV.y;",
			"		float s = 1.0 - t;",
			"		float soft = lean * 2.0 / 3.0;",
			"		vec2 b = vec2(0.0, -len / 3.0);",
			"		vec2 c = vec2(sin(soft), -cos(soft)) * len * 2.0 / 3.0;",
			"		vec2 d = vec2(sin(lean), -cos(lean)) * len;",
			"		vec2 at = 3.0 * s * s * t * b + 3.0 * s * t * t * c + t * t * t * d;",
			"		vec2 way = normalize(3.0 * s * s * b + 6.0 * s * t * (c - b) + 3.0 * t * t * (d - c));",
			"		at += vec2(-way.y, way.x) * (UV.x - 0.5);",
			"		VERTEX = vec3(at, 0.0);",
			"	}",
			"}",
			"void fragment() {",
			"	vec4 tex = texture(albedo, vec2(UV.x, UV.y * tiles));",
			"	ALBEDO = tex.rgb;",
			"	ALPHA = tex.a;",
			"}",
		])
	var material := ShaderMaterial.new()
	material.shader = _rope_shader
	material.set_shader_parameter("albedo", _VINE_TEX)
	material.set_shader_parameter("tiles", tiles)
	material.set_shader_parameter("len", length)
	return material
