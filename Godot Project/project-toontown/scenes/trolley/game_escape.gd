extends "res://scenes/trolley/trolley_minigame.gd"

## Toon Escape. The course is the original Toon Blitz sections: run and jump
## along them, squirt the Cogs, and reach the elevator before the clock ends.
##
## The riders share one course. Whoever takes a treasure first has it, and a Cog needs a
## squirt for every rider. Everyone's points, falls and squirts go through tell().

const _PANEL := preload("res://scenes/trolley/escape_panel.gd")
const _SPEED := 12.0
## The walker falls at twice real gravity, so a jump clears one floor and no more.
const _GRAVITY := 64.348
const _JUMP := 30.0
const _BODY := 3.2
## The ball around the toon's body that walls push on.
const _GIRTH := 1.4
## The slightly bigger one that notices Cogs, treasures and save points.
const _TOUCH_AT := 1.3
const _TOUCH := 1.456
const _COG_REACH := _TOUCH + 2.0
const _GEM_REACH := _TOUCH + 1.3
const _SAVE_REACH := _TOUCH + 3.0
## The water flies from 1 to 11 in front of the toon, between these times.
const _WATER_FROM := 0.15
const _WATER_TO := 0.4
const _WATER_HIGH := 3.0
const _WATER_REACH := 2.2
const _SHOT := 0.875
const _DEATH := 61.0 / 24.0
const _GEM_WAIT := 2.4
## A stomper rests this long at the bottom, on top of its beat, while its dust clears.
const _DUST := 0.4
const _FLAT := 2.5
const _START_X := -40.0
const _LAST_WAIT := 1.0
const _SHOW_SCORES := 4.0
const _RUN_IN := 1.5
const _FILES := {
	"00": "res://assets/minigames/toonblitz_block.glb",
	"01": "res://assets/minigames/toonblitz_block12.glb",
	"02": "res://assets/minigames/toonblitz_block6.glb",
	"03": "res://assets/minigames/toonblitz_block3.glb",
}
const _ICONS: PackedStringArray = [
	"res://assets/minigames/sales_icon.glb",
	"res://assets/minigames/money_icon.glb",
	"res://assets/minigames/legal_icon.glb",
	"res://assets/minigames/corp_icon.glb",
]

var _course: Dictionary = {}
var _x := -39.0
var _z := 13.59
var _vx := 0.0
var _vz := 0.0
var _heading := -90.0
var _grounded := true
var _y := 0.0
var _up_was_down := false
var _fire_was_down := true
## "run", "hurt", "squish", "fall" or "win", and how long it has been that.
var _mode := "run"
var _mode_age := 0.0
var _hurt_way := 1.0
var _shot_age := -1.0
var _shot_hits: Array[int] = []
## A squashed toon cannot be squashed again for four seconds.
var _stunned := 0.0
var _exit_x := 0.0
var _goal_x := 0.0
var _elevator: Node3D
var _win_from := Vector3.INF
var _win_age := 0.0
var _size := Vector3.ONE
var _respawn := Vector2(-39.0, 13.59)
var _bonus := 15
var _solids: Array[Dictionary] = []
var _enemies: Array[Dictionary] = []
var _treasures: Array[Dictionary] = []
var _stompers: Array[Dictionary] = []
var _checks: Array[Dictionary] = []
var _sprays: Array[Dictionary] = []
var _dying: Array[Dictionary] = []
var _blinks: Array[Dictionary] = []
var _panel: _PANEL
var _hum: AudioStreamPlayer
## One score card, total and finish per rider, in seat order. The local toon's card is _board.
var _cards: Array[MinigameBoard] = []
var _totals: Array[int] = [0, 0, 0, 0]
var _done: Array[bool] = [false, false, false, false]
var _timed_out := false
var _late := 0.0
var _all_done := 0.0
var _cards_age := -1.0


func _init() -> void:
	title = "Toon Escape"
	instructions = "Escape from the Cog den as soon as you can. Use arrow keys to run/jump and Ctrl to squirt a Cog. Collect Cog treasures to gain even more points. Escape without getting hurt or falling for a Perfect bonus!"
	if party_size() > 1:
		instructions += " If everyone escapes, the whole group gets a bonus!"
	duration = 150.0


func _build() -> void:
	var text := FileAccess.get_file_as_string("res://assets/minigames/toon_escape.json")
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		_course = parsed
	_show("res://assets/minigames/toonblitz.glb")
	var hood := _hood_key()
	duration = float(_course.get("duration", {}).get(hood, 150))
	_bonus = int(_course.get("bonus", {}).get(hood, 15))
	_lay_course(hood)
	_x = -39.0 + float(party_index())
	_z = 13.59
	_respawn = Vector2(_x, _z)
	_make_toon(_panda(_x, 0.0, _z))
	_toon.rotation_degrees = Vector3(-90.0, _heading, 0.0)
	_size = _toon.scale
	_camera.fov = 40.0
	_camera.far = 2000.0
	_frame()
	show_board("avatar")
	_make_cards()
	_make_panel(int(_course.get("count", {}).get(hood, 5)))


func begin() -> void:
	super.begin()
	for card in _cards:
		card.visible = true
	_panel.visible = true
	_hum = _loop_sfx("TB_propeller", 0.001)


func _process(delta: float) -> void:
	super._process(delta)
	if not playing and not _over:
		_toon.set_locomotion(0.0, false, false, delta)
		_note_rider(delta)


func _play(delta: float) -> void:
	_mode_age += delta
	_stunned = maxf(_stunned - delta, 0.0)
	_slide_pieces(delta)
	# A toon that gets there up high has a second to land first.
	if _mode == "win" and (_win_from != Vector3.INF or _mode_age >= 1.0):
		_enter_elevator(delta)
	else:
		_move_toon(delta)
	if _mode == "run" and not _timed_out:
		_touch_checkpoint()
		_touch_treasure()
	_touch_enemy()
	_tick_shot(delta)
	_tick_deaths(delta)
	_tick_treasures(delta)
	_tick_sprays(delta)
	_tick_blinks(delta)
	_put_toon(delta)
	_frame()
	_show_progress()
	_wrap_up(delta)


func _move_toon(delta: float) -> void:
	match _mode:
		"run":
			if _timed_out:
				_vx = 0.0
			else:
				_steer()
		"hurt":
			_vx = _hurt_way * 12.0 if _mode_age < 0.75 else 0.0
			if _mode_age >= _hurt_span():
				_set_mode("run")
		"squish":
			_vx = 0.0
			if _mode_age >= _FLAT:
				_set_mode("run")
		"win":
			_vx = 0.0
		"fall":
			_vx = 0.0
			if _mode_age >= 1.0:
				_x = _respawn.x
				_z = _respawn.y
				_vz = 0.0
				_set_mode("run")
				_blink(_toon, 2.0)
	# The middle speed of the frame, or a slow frame rate makes the jump too low for the next floor.
	var rise := (_vz - _GRAVITY * delta * 0.5) * delta
	_vz -= _GRAVITY * delta
	var old_x := _x
	_x += _vx * delta
	_push_walls(old_x)
	_land(_z, _z + rise)
	if _grounded:
		_ride()
	if _z < -2.0 and _mode != "fall" and _mode != "win":
		_drop()


func _set_mode(mode: String) -> void:
	_mode = mode
	_mode_age = 0.0
	_toon.release_pose()


## The clock ran out. The toon stops where it is, and the scores come up once everyone is done.
func _end() -> void:
	if _timed_out:
		return
	_timed_out = true
	_hold_clock = true
	duration = 0.001
	if _mode != "win":
		tell(["late"])


func _wrap_up(delta: float) -> void:
	if _cards_age >= 0.0:
		_cards_age += delta
		var shut := clampf((_cards_age - _RUN_IN) / 2.0, 0.0, 1.0) * 3.02
		for door: String in ["doorL", "doorR"]:
			var leaf := _elevator.find_child(door, true, false) as Node3D if _elevator != null else null
			if leaf != null:
				leaf.position.x = shut if door == "doorL" else -shut
		if _cards_age >= _SHOW_SCORES:
			# Toons get the root of five times their points, and always a bean.
			payout = float(maxi(1, int(sqrt(float(maxi(score, 0)) * 5.0))))
			super._end()
		return
	if _timed_out:
		_late += delta
	for peer in riders_left():
		var seat := _seat_of(peer)
		if seat >= 0 and not _done[seat] and _late < 6.0:
			return
	_all_done += delta
	_clock_face.visible = false
	_clock_num.visible = false
	if _all_done >= _LAST_WAIT:
		_show_cards()


func _show_cards() -> void:
	_cards_age = 0.0
	_hold_clock = true
	duration = maxf(duration, 0.001)
	_panel.visible = false
	if _tags != null and _tags.layer != null:
		_tags.layer.visible = false
	var spots: Array = [
		[Vector2(0.0, -0.6)],
		[Vector2(-0.7, -0.6), Vector2(0.7, -0.6)],
		[Vector2(0.0, -0.6), Vector2(-0.7, -0.6), Vector2(0.7, -0.6)],
		[Vector2(-0.7, 0.6), Vector2(0.7, 0.6), Vector2(-0.7, -0.6), Vector2(0.7, -0.6)],
	][_cards.size() - 1]
	for index in _cards.size():
		_cards[index].present(spots[index], 0.5)


# --- what the riders tell each other --------------------------------------


# Riders who have been hurt, squished, or fallen.
var _bruised: Array[int] = []


func _heard(peer: int, note: Array) -> void:
	var seat := _seat_of(peer)
	if seat < 0:
		return
	var mine := seat == party_index()
	var index := int(note[1]) if note.size() > 1 else 0
	if String(note[0]) in ["hurt", "squish", "fall"]:
		_bruised.append(peer)
	match String(note[0]):
		"gem":
			if index < 0 or index >= _treasures.size() or bool(_treasures[index]["paid"]):
				return
			_treasures[index]["paid"] = true
			_treasures[index]["taken"] = true
			(_treasures[index]["node"] as Node3D).visible = false
			_add_points(seat, int(_treasures[index]["value"]))
		"shot":
			if index < 0 or index >= _enemies.size() or int(_enemies[index]["hp"]) <= 0:
				return
			_enemies[index]["hp"] = int(_enemies[index]["hp"]) - 1
			if int(_enemies[index]["hp"]) <= 0:
				_defeat(index)
			elif not mine:
				_soak(index)
		"hurt", "squish":
			_add_points(seat, -1)
			if not mine:
				_blink(_actor_of(seat), 2.0 if note[0] == "hurt" else 3.0)
		"fall":
			if not mine:
				_blink(_actor_of(seat), 2.0)
		"fire":
			if not mine:
				_sprays.append({"actor": _actor_of(seat), "age": -0.1})
		"win":
			_done[seat] = true
			_helped.append(peer)
			if not _bruised.has(peer):
				_flawless.append(peer)
			_add_points(seat, index)
			if mine:
				_sfx("threeSparkles")
		"late":
			_done[seat] = true


func _add_points(seat: int, points: int) -> void:
	_totals[seat] += points
	if seat == party_index():
		score = _totals[seat]
	_cards[seat].sync(_totals[seat])
	_panel.pop(seat, points, _actor_of(seat))


func _seat_of(peer: int) -> int:
	for index in party_size():
		if party_peer(index) == peer:
			return index
	return -1


func _actor_of(seat: int) -> ToonActor:
	return _toon if seat == party_index() else _remotes.actor_for(party_peer(seat))


# --- the screen -----------------------------------------------------------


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


func _make_panel(sections: int) -> void:
	var layer := CanvasLayer.new()
	# Over the name tags, so the floating points are not hidden.
	layer.layer = 31
	add_child(layer)
	_panel = _PANEL.new()
	_panel.camera = _camera
	_panel.sections = maxi(sections, 1)
	for index in party_size():
		var rider: Dictionary = _RIDE.riders[index] if index < _RIDE.riders.size() else {}
		var look: Dictionary = rider.get("style", {})
		if look.is_empty() and index == party_index() and ToonRoster.selected_style() != null:
			look = ToonRoster.selected_style().to_dict()
		_panel.riders.append({"peer": party_peer(index), "style": look, "worn": rider.get("accessories", {}), "along": 0.0, "mine": index == party_index()})
	_panel.visible = false
	layer.add_child(_panel)


func _show_progress() -> void:
	for index in _panel.riders.size():
		var actor := _actor_of(index)
		if actor != null:
			_arm(actor)
			_panel.riders[index]["along"] = clampf((actor.position.x - _START_X) / maxf(_goal_x - _START_X, 1.0), 0.0, 1.0)


func _hood_key() -> String:
	var key := str(int(_RIDE.hood))
	var durations: Dictionary = _course.get("duration", {})
	if durations.has(key):
		return key
	return "2000"


func _lay_course(hood: String) -> void:
	_place_props(-48.0)
	for piece in _course.get("startBlocks", []):
		_place_block(piece, -48.0)
	var origin := -24.0
	var picked: Array = _pick_sections(hood)
	for section_id in picked:
		var section: Dictionary = _course["sections"][str(int(section_id))]
		_place_section(section, origin, false)
		origin += float(section["length"])
	var ending: Dictionary = _course["sections"]["end"]
	_place_section(ending, origin, true)
	_exit_x = origin + 52.0
	var wall := _spawn("res://assets/minigames/toonblitz_wall.glb", origin + 100.0, 0.0, 4.0, 0.8)
	_keep_solid(wall)
	_spawn("res://assets/minigames/toonblitz_arrow.glb", origin + 6.0, 1.5, 12.76)
	_elevator = _spawn("res://assets/minigames/toonblitz_elevator.glb", _exit_x, -2.0, 12.7)


func _place_props(origin: float) -> void:
	var wall := _spawn("res://assets/minigames/toonblitz_wall.glb", origin - 28.0, 0.0, 4.0, 0.8)
	_keep_solid(wall)
	_spawn("res://assets/minigames/toonblitz_start.glb", origin + 12.0, 0.0, 44.0)
	_spawn("res://assets/minigames/toonblitz_arrow.glb", origin + 23.0, 1.5, 12.76)


func _pick_sections(hood: String) -> Array:
	var weights: Array = _course.get("weights", {}).get(hood, [])
	var bag: Array[int] = []
	for index in weights.size():
		var row: Array = weights[index]
		var difficulty := int(row[0])
		for _copy in int(row[1]):
			bag.append(difficulty)
	var wanted: Array[int] = []
	var count := int(_course.get("count", {}).get(hood, 5))
	for _index in count:
		if bag.is_empty():
			break
		wanted.append(bag[_index_of(bag)])
	wanted.sort()
	var buckets: Array = [[], [], [], [], [], []]
	for section_id in _course.get("pool", []):
		var info: Dictionary = _course["sections"][str(int(section_id))]
		var bucket: Array = buckets[int(info["difficulty"])]
		bucket.append(int(section_id))
		buckets[int(info["difficulty"])] = bucket
	var chosen: Array = []
	for target in wanted:
		var difficulty := int(target)
		var guard := 0
		while (buckets[difficulty] as Array).is_empty():
			difficulty += 1
			if difficulty >= 5:
				difficulty = 0
				guard += 1
				if guard > 1:
					break
		if guard > 1:
			continue
		var open_bucket: Array = buckets[difficulty]
		var at := _index_of(open_bucket)
		chosen.append(open_bucket[at])
		open_bucket.remove_at(at)
		buckets[difficulty] = open_bucket
	return chosen


func _place_section(section: Dictionary, origin: float, victory: bool) -> void:
	for piece in section.get("blocks", []):
		_place_block(piece, origin)
	var enemy_ids := _subset(section.get("enemyRange", [0, 0]), int(_course.get("enemies", {}).get(_hood_key(), 100)), section.get("enemies", []).size())
	for enemy_id in enemy_ids:
		var enemies: Array = section["enemies"]
		_place_enemy(enemies[enemy_id], origin)
	var treasure_ids := _subset(section.get("treasureRange", [0, 0]), int(_course.get("treasures", {}).get(_hood_key(), 100)), section.get("treasures", []).size())
	for treasure_id in treasure_ids:
		var spots: Array = section["treasures"]
		var spot: Array = spots[treasure_id]
		_place_treasure(origin + float(spot[0]), float(spot[2]), _treasure_value(), 0.0)
	var spawn_ids := _subset(section.get("spawnRange", [0, 0]), int(_course.get("spawns", {}).get(_hood_key(), 100)), section.get("spawns", []).size())
	for spawn_index in spawn_ids.size():
		var spawn_id: int = spawn_ids[spawn_index]
		var points: Array = section["spawns"]
		var point: Dictionary = points[spawn_id]
		var save: Array = point["save"]
		var load_at: Array = point.get("load", save)
		var last := victory and spawn_index == spawn_ids.size() - 1
		_checks.append({
			"x": origin + float(save[0]),
			"z": float(save[2]),
			"load_x": origin + float(load_at[0]),
			"load_z": float(load_at[2]),
			"win": last,
			"near": false,
		})
		if last:
			_goal_x = origin + float(save[0])
	var stomper_ids := _subset(section.get("stomperRange", [0, 0]), int(_course.get("stomperPercent", {}).get(_hood_key(), 100)), section.get("stompers", []).size())
	for stomper_id in stomper_ids:
		var stompers: Array = section["stompers"]
		_place_stomper(stompers[stomper_id], origin)


func _subset(span: Variant, percent: int, total: int) -> Array[int]:
	var picked: Array[int] = []
	if total <= 0:
		return picked
	var limits: Array = span
	var minimum := int(limits[0]) if limits.size() > 1 else 0
	var maximum := int(limits[1]) if limits.size() > 1 else 0
	var want := int(float(maximum) * float(percent) / 100.0)
	if want < minimum:
		want = minimum
	if want > total:
		want = total
	var bag: Array[int] = []
	for index in total:
		bag.append(index)
	for _step in want:
		if bag.is_empty():
			break
		var at := _index_of(bag)
		picked.append(bag[at])
		bag.remove_at(at)
	picked.sort()
	return picked


func _index_of(bag: Array) -> int:
	if bag.size() <= 1:
		return 0
	return shared_int(bag.size())


func _treasure_value() -> int:
	var roll := shared_int(10)
	if roll < 4:
		return 1
	if roll < 7:
		return 2
	if roll < 9:
		return 3
	return 4


func _place_block(piece: Dictionary, origin: float) -> void:
	var kinds: Dictionary = _course.get("blocks", {})
	var kind: Dictionary = kinds.get(piece.get("type", ""), {})
	var file := String(kind.get("file", "00"))
	var hpr: Array = kind.get("hpr", [0, 0, 0])
	var the_scale: Array = kind.get("scale", [1, 1, 1])
	var pos: Array = piece["pos"]
	var node := _shaped(_FILES.get(file, _FILES["00"]), origin + float(pos[0]), float(pos[1]), float(pos[2]), float(hpr[0]), float(hpr[1]), float(hpr[2]), float(the_scale[0]), float(the_scale[1]), float(the_scale[2]))
	if node == null:
		return
	var solid := _keep_solid(node)
	if piece.has("end"):
		var ending: Array = piece["end"]
		solid["end"] = Vector3(origin + float(ending[0]), float(ending[2]), -float(ending[1]))
		solid["start"] = node.position
		solid["time"] = float(piece.get("time", 2.0))
		solid["age"] = 0.0
		_solids[_solids.size() - 1] = solid


func _place_enemy(info: Dictionary, origin: float) -> void:
	var pos: Array = info["pos"]
	var ending: Array = info["end"]
	var suit := StreetCog.new()
	add_child(suit)
	var walk := {"walk": {"fps": 24.0}}
	suit.present(_suit_row(String(info.get("code", "tm"))), {"a": walk, "b": walk, "c": walk})
	suit.set_process(false)
	suit.position = _panda(origin + float(pos[0]), float(pos[1]), float(pos[2]))
	var vertical := absf(float(ending[2]) - float(pos[2])) > 0.0
	_face_suit(suit, 90.0 if vertical else -90.0)
	var enemy := {
		"node": suit,
		"x": origin + float(pos[0]),
		"z": float(pos[2]),
		"x0": origin + float(pos[0]),
		"z0": float(pos[2]),
		"x1": origin + float(ending[0]),
		"z1": float(ending[2]),
		"time": float(info.get("time", 3.5)),
		"age": 0.0,
		"alive": true,
		"hp": party_size(),
		"near": false,
		"rising": true,
		"vertical": vertical,
	}
	if vertical:
		enemy["propeller"] = _add_propeller(suit)
		suit._ensure_landing()
	_enemies.append(enemy)


func _suit_row(code: String) -> Dictionary:
	for item in CogCatalog.cog_rows():
		if item is Dictionary and String((item as Dictionary).get("code", "")) == code:
			return (item as Dictionary).duplicate()
	return {"code": code, "name": code, "dept": "c", "body": "c", "height": 4.0}


## A treasure from a Cog comes out a while after the Cog goes down.
func _place_treasure(x: float, z: float, value: int, wait: float) -> void:
	var which := clampi(value, 1, 4) - 1
	var icon := _spawn(_ICONS[which], x, 0.0, z, 2.5)
	if icon == null:
		icon = Node3D.new()
		add_child(icon)
	icon.visible = wait <= 0.0
	_treasures.append({"node": icon, "x": x, "z": z, "value": value, "wait": wait, "taken": false, "paid": false})


func _place_stomper(info: Dictionary, origin: float) -> void:
	var pos: Array = info["pos"]
	var kind := str(int(info.get("type", 1)))
	var spec: Dictionary = _course.get("stomperTypes", {}).get(kind, {})
	var sized := float(spec.get("scale", 2.0))
	var node := _spawn("res://assets/minigames/toonblitz_stomper.glb", origin + float(pos[0]), float(pos[1]), float(pos[2]))
	if node == null:
		return
	node.scale = Vector3.ONE * sized
	var base_block := node.find_child("block", true, false) as Node3D
	if base_block != null and sized != 0.0:
		base_block.scale = Vector3.ONE / sized
		# The block over a stomper is part of the floor above.
		_keep_solid(base_block)
	var head_span: Array = spec.get("head", [0.0, -4.0])
	var shaft_span: Array = spec.get("shaft", [1.0, 6.75])
	_stompers.append({
		"node": node,
		"head": node.find_child("head", true, false),
		"shaft": node.find_child("shaft", true, false),
		"x": origin + float(pos[0]),
		"z": float(pos[2]),
		"scale": sized,
		"period": float(info.get("period", 2.0)),
		"age": 0.0,
		"head0": float(head_span[0]),
		"head1": float(head_span[1]),
		"shaft0": float(shaft_span[0]),
		"shaft1": float(shaft_span[1]),
		"down": false,
		"head_z": float(head_span[1]),
		"stash": 0.0,
	})


func _shaped(path: String, x: float, y: float, z: float, heading: float, pitch: float, roll: float, sx: float, sy: float, sz: float) -> Node3D:
	var node := _spawn(path, x, y, z)
	if node == null:
		return null
	var model := node.get_child(0) as Node3D
	if model == null:
		return node
	var turn := Quaternion(Vector3(0, 0, 1), deg_to_rad(heading))
	var tilt := Quaternion(Vector3(1, 0, 0), deg_to_rad(pitch))
	var twist := Quaternion(Vector3(0, 1, 0), deg_to_rad(roll))
	# The file's own turn stands the block up. Everything else happens inside it.
	model.basis = model.basis * Basis(turn * tilt * twist) * Basis.from_scale(Vector3(sx, sy, sz))
	return node


func _keep_solid(node: Node3D) -> Dictionary:
	var empty := {}
	if node == null:
		return empty
	var box := AABB()
	var first := true
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_node := child as MeshInstance3D
		if mesh_node.mesh == null:
			continue
		var world := mesh_node.global_transform * mesh_node.get_aabb()
		if first:
			box = world
			first = false
		else:
			box = box.merge(world)
	if first:
		return empty
	var solid := {
		"node": node,
		"base": node.position,
		"minx": box.position.x,
		"maxx": box.position.x + box.size.x,
		"minz": box.position.y,
		"maxz": box.position.y + box.size.y,
	}
	_solids.append(solid)
	return solid


func _box_of(solid: Dictionary) -> Dictionary:
	var node := solid["node"] as Node3D
	var shift := Vector3.ZERO
	if node != null and is_instance_valid(node):
		var base_at: Vector3 = solid["base"]
		shift = node.position - base_at
	return {
		"minx": float(solid["minx"]) + shift.x,
		"maxx": float(solid["maxx"]) + shift.x,
		"minz": float(solid["minz"]) + shift.y,
		"maxz": float(solid["maxz"]) + shift.y,
	}


func _steer() -> void:
	var move := _stick()
	_vx = signf(move.x) * _SPEED if absf(move.x) > 0.1 else 0.0
	if _vx != 0.0:
		_heading = -90.0 if _vx > 0.0 else 90.0
	var jumping := move.y > 0.1
	if jumping and not _up_was_down and _grounded and not _head_blocked():
		_vz = _JUMP
		_grounded = false
		_sfx("MG_sfx_vine_game_jump", 0.7)
	_up_was_down = jumping
	var key := false
	if not (get_viewport().gui_get_focus_owner() is LineEdit):
		key = Keybinds.held("jump") or Input.is_physical_key_pressed(KEY_CTRL)
	if key and not _fire_was_down and _shot_age < 0.0:
		_shot_age = 0.0
		_shot_hits.clear()
		_sprays.append({"actor": _toon, "age": -0.1})
		_sfx("AA_squirt_seltzer_miss", 0.7)
		tell(["fire"])
	_fire_was_down = key


func _head_blocked() -> bool:
	var crown := _z + _BODY + 0.4
	for solid in _solids:
		var box := _box_of(solid)
		if _x < float(box["minx"]) or _x > float(box["maxx"]):
			continue
		if crown > float(box["minz"]) and _z + 1.0 < float(box["maxz"]):
			return true
	return false


## Walls push on a ball around the middle of the toon, so a corner near its feet or its head
## pushes less. A stomper is a wall from its head up to the ceiling.
func _push_walls(old_x: float) -> void:
	for solid in _solids:
		var box := _box_of(solid)
		_push_wall(old_x, float(box["minx"]), float(box["maxx"]), float(box["minz"]), float(box["maxz"]))
	for stomper in _stompers:
		if float(stomper["stash"]) > 0.0:
			continue
		var half := float(stomper["scale"])
		var at := float(stomper["x"])
		var low := float(stomper["z"]) + float(stomper["head_z"]) * half
		_push_wall(old_x, at - half, at + half, low, float(stomper["z"]) + half * 2.0)


func _push_wall(old_x: float, minx: float, maxx: float, minz: float, maxz: float) -> void:
	var middle := _z + _GIRTH
	var off := maxf(maxf(minz - middle, middle - maxz), 0.0)
	if off >= _GIRTH - 0.01:
		return
	var reach := sqrt(_GIRTH * _GIRTH - off * off)
	if old_x <= minx:
		_x = minf(_x, minx - reach)
	elif old_x >= maxx:
		_x = maxf(_x, maxx + reach)


func _land(old_z: float, next_z: float) -> void:
	_grounded = false
	if _vz > 0.0:
		var crown := next_z + _BODY
		for solid in _solids:
			var box := _box_of(solid)
			if _x < float(box["minx"]) + 0.2 or _x > float(box["maxx"]) - 0.2:
				continue
			if old_z + _BODY <= float(box["minz"]) and crown >= float(box["minz"]):
				next_z = float(box["minz"]) - _BODY
				_vz = 0.0
				_sfx("AV_collision", 0.5)
				break
		_z = next_z
		return
	var floor_z := -999.0
	var support := -1
	for index in _solids.size():
		var box := _box_of(_solids[index])
		if _x < float(box["minx"]) or _x > float(box["maxx"]):
			continue
		var top := float(box["maxz"])
		if old_z >= top - 0.2 and next_z <= top and top > floor_z:
			floor_z = top
			support = index
	if support >= 0:
		_z = floor_z
		_vz = 0.0
		_grounded = true
		_support = support
		return
	_support = -1
	_z = next_z


var _support := -1


func _ride() -> void:
	if _support < 0 or _support >= _solids.size():
		return
	var solid: Dictionary = _solids[_support]
	if not solid.has("start"):
		return
	var node := solid["node"] as Node3D
	if node == null:
		return
	var previous: Vector3 = solid.get("prev", node.position)
	var step := node.position - previous
	_x += step.x
	_z += step.y


func _slide_pieces(delta: float) -> void:
	for index in _solids.size():
		var solid: Dictionary = _solids[index]
		if not solid.has("start"):
			continue
		var node := solid["node"] as Node3D
		if node == null:
			continue
		solid["prev"] = node.position
		var age := float(solid["age"]) + delta
		solid["age"] = age
		var span := maxf(float(solid["time"]), 0.1)
		var loop := fmod(age, span * 2.0)
		var along := loop / span
		if along > 1.0:
			along = 2.0 - along
		var start_at: Vector3 = solid["start"]
		var end_at: Vector3 = solid["end"]
		node.position = start_at.lerp(end_at, along)
		_solids[index] = solid
	var loudest := 0.0
	for enemy in _enemies:
		if not enemy["alive"]:
			continue
		var age := float(enemy["age"]) + delta
		enemy["age"] = age
		var span := maxf(float(enemy["time"]), 0.1)
		var along := fmod(age, span * 2.0) / span
		var forward := along <= 1.0
		if not forward:
			along = 2.0 - along
		if enemy["vertical"]:
			along = along * along * (3.0 - 2.0 * along)
		enemy["rising"] = forward
		enemy["x"] = lerpf(float(enemy["x0"]), float(enemy["x1"]), along)
		enemy["z"] = lerpf(float(enemy["z0"]), float(enemy["z1"]), along)
		var suit := enemy["node"] as StreetCog
		suit.position = _panda(float(enemy["x"]), 0.0, float(enemy["z"]))
		var far := absf(float(enemy["x"]) - _x)
		if far > 50.0:
			continue
		if enemy["vertical"]:
			loudest = maxf(loudest, 1.0 - far / 50.0)
			var propeller := enemy.get("propeller") as Node3D
			if propeller != null:
				propeller.rotate_object_local(Vector3.UP, delta * 28.0)
			# The legs kick through part of the landing clip, back and forth at half speed.
			var kick := 8.0 + pingpong(age * 12.0, 20.0)
			suit._pose_clip(suit._landing, int(kick), int(kick) + 1, kick - floorf(kick))
		else:
			var facing := -90.0 if float(enemy["x1"]) > float(enemy["x0"]) else 90.0
			_face_suit(suit, facing if forward else -facing)
			suit._march(delta)
	if _hum != null:
		_hum.volume_db = linear_to_db(maxf(loudest * 0.4, 0.001))
	for index in _stompers.size():
		var stomper: Dictionary = _stompers[index]
		var age := float(stomper["age"]) + delta
		stomper["age"] = age
		var period := maxf(float(stomper["period"]), 0.2)
		stomper["stash"] = maxf(float(stomper["stash"]) - delta, 0.0)
		var beat := fmod(age, period + _DUST)
		if beat - delta < period and beat >= period and absf(float(stomper["x"]) - _x) < 40.0:
			_sound("res://assets/cog_hq/audio/CHQ_FACT_stomper_small.ogg", 0.3)
		# The head stays down while the dust clears.
		var t := beat / period if beat < period else 0.0
		var head0 := float(stomper["head0"])
		var head1 := float(stomper["head1"])
		var span := head1 - head0
		var head_z := head1
		var going_down := false
		if t < 0.2:
			head_z = head1
		elif t < 0.95:
			head_z = head1 + (t - 0.2) * -span / 0.75
		else:
			head_z = -span + (t - 0.95) * span / 0.05 + head1
			going_down = true
		var head := stomper["head"] as Node3D
		if head != null:
			head.position.z = head_z
		var shaft := stomper["shaft"] as Node3D
		if shaft != null and absf(span) > 0.001:
			var stretched := float(stomper["shaft0"]) + (head_z - head0) * (float(stomper["shaft1"]) - float(stomper["shaft0"])) / span
			shaft.scale = Vector3(1.0, 1.0, stretched)
		var was_down: bool = stomper["down"]
		var started: bool = going_down and not was_down
		stomper["down"] = going_down
		stomper["head_z"] = head_z
		if started:
			_try_squish(stomper)


func _try_squish(stomper: Dictionary) -> void:
	if _mode != "run" or _stunned > 0.0:
		return
	var sized := float(stomper["scale"])
	var low := float(stomper["z"]) + float(stomper["head1"]) * sized
	var high := float(stomper["z"]) + float(stomper["head_z"]) * sized
	if absf(_x - float(stomper["x"])) >= sized or _z <= low or _z >= high:
		return
	stomper["stash"] = _FLAT
	_stunned = 4.0
	_set_mode("squish")
	_toon.flash_stun()
	_blink(_toon, 3.0)
	var animal := String(ToonSpeech._ANIMAL.get(_toon.species(), ""))
	_sound("res://assets/audio/dial/AV_%s_exclaim.mp3" % animal, 1.0)
	_sfx("toon_decompress")
	tell(["squish"])


## One squirt. It can catch every Cog in its way, once each.
func _tick_shot(delta: float) -> void:
	if _shot_age < 0.0:
		return
	var before := _shot_age
	_shot_age += delta
	if _shot_age > _WATER_FROM and before < _WATER_TO:
		var way := -1.0 if _heading > 0.0 else 1.0
		var from := _x + way * _water_at(before)
		var to := _x + way * _water_at(_shot_age)
		for index in _enemies.size():
			var enemy := _enemies[index]
			if not enemy["alive"] or index in _shot_hits:
				continue
			var middle := Vector2(float(enemy["x"]), float(enemy["z"]) + 2.0)
			var near := Vector2(clampf(middle.x, minf(from, to), maxf(from, to)), _z + _WATER_HIGH)
			if near.distance_to(middle) <= _WATER_REACH:
				_shot_hits.append(index)
				_soak(index)
				tell(["shot", index])
	if _shot_age >= _SHOT:
		_shot_age = -1.0
		if _mode == "run":
			_toon.release_pose()


func _water_at(age: float) -> float:
	return 1.0 + 10.0 * clampf((age - _WATER_FROM) / (_WATER_TO - _WATER_FROM), 0.0, 1.0)


## A hit that did not finish the Cog. It blinks red and drips.
func _soak(index: int) -> void:
	var suit := _enemies[index]["node"] as StreetCog
	_blink(suit, 2.0)
	_sfx("Seltzer_squirt_2dgame_hit")
	var splash := _prop("res://assets/battle/props/splat.glb")
	if splash == null:
		return
	add_child(splash)
	splash.position = suit.position + Vector3(0.0, suit.height * 0.5, 2.0)
	_tint(splash, Color(0.75, 0.88, 1.0))
	splash.scale = Vector3.ONE * 0.1
	var tween := create_tween()
	tween.tween_property(splash, "scale", Vector3.ONE * 0.9, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.1)
	tween.tween_callback(splash.queue_free)


## doDeathTrack. The Cog spins and falls apart, and then its treasure comes out.
func _defeat(index: int) -> void:
	var enemy := _enemies[index]
	enemy["alive"] = false
	var suit := enemy["node"] as StreetCog
	_stop_blink(suit)
	var propeller := enemy.get("propeller") as Node3D
	if propeller != null:
		propeller.visible = false
	var drift := 0.0
	if enemy["vertical"]:
		drift = 2.0 if enemy["rising"] else -2.0
	_dying.append({"node": suit, "age": 0.0, "from": suit.position, "drift": drift})
	_sound("res://assets/audio/battle/Cog_Death.ogg", 0.8, 0.6)
	_place_treasure(float(enemy["x"]), float(enemy["z"]) + suit.height * 0.5, party_size(), _GEM_WAIT)


func _tick_deaths(delta: float) -> void:
	for index in range(_dying.size() - 1, -1, -1):
		var row := _dying[index]
		var suit := row["node"] as StreetCog
		var before := float(row["age"])
		row["age"] = before + delta
		if before < 1.6 and before + delta >= 1.6:
			_sound("res://assets/audio/battle/ENC_cogfall_apart.ogg", 0.32)
		if before + delta >= _DEATH:
			suit.queue_free()
			_dying.remove_at(index)
			continue
		var u := clampf((before + delta) / 1.5, 0.0, 1.0)
		suit.position = row["from"] + Vector3(0.0, float(row["drift"]) * u * u * (3.0 - 2.0 * u), 0.0)
		suit.play_lose(80.0 / 24.0 + before + delta)


func _tick_treasures(delta: float) -> void:
	for item in _treasures:
		if float(item["wait"]) <= -0.5 or item["taken"]:
			continue
		var before := float(item["wait"])
		if before == 0.0:
			continue
		item["wait"] = before - delta
		var icon := item["node"] as Node3D
		if before > 0.0 and before - delta <= 0.0:
			icon.visible = true
			_sfx("sparkly", 0.6)
		for mesh in icon.find_children("*", "GeometryInstance3D", true, false):
			(mesh as GeometryInstance3D).transparency = clampf(1.0 + (before - delta) / 0.5, 0.0, 1.0)


## Only a new touch counts, so a toon that ends up inside a Cog is not hit twice.
func _touch_enemy() -> void:
	for enemy in _enemies:
		if not enemy["alive"]:
			continue
		var gap := Vector2(float(enemy["x"]) - _x, float(enemy["z"]) + 2.0 - _z - _TOUCH_AT)
		var near := gap.length() <= _COG_REACH
		if near and not enemy["near"] and _mode == "run":
			_hurt()
		enemy["near"] = near


func _hurt() -> void:
	_set_mode("hurt")
	_vz = 12.0
	_grounded = false
	_hurt_way = -1.0 if _heading < 0.0 else 1.0
	_blink(_toon, 2.0)
	_sfx("MG_cannon_hit_dirt", 0.7)
	tell(["hurt"])


## The first 22 frames are stretched as if the whole fall took four seconds, and the rest play
## at their own speed.
func _hurt_span() -> float:
	var frames := _toon.action_length("slip-backward") * 24.0 + 1.0
	return 88.0 / (frames - 2.0) + (frames - 23.0) / 24.0


func _hurt_pose() -> float:
	var frames := _toon.action_length("slip-backward") * 24.0 + 1.0
	var slow := 88.0 / (frames - 2.0)
	if _mode_age < slow:
		return (1.0 + 22.0 * _mode_age / slow) / 24.0
	return 23.0 / 24.0 + _mode_age - slow


func _touch_treasure() -> void:
	for index in _treasures.size():
		var item := _treasures[index]
		if item["taken"] or float(item["wait"]) > 0.0:
			continue
		if Vector2(float(item["x"]) - _x, float(item["z"]) - _z - _TOUCH_AT).length() > _GEM_REACH:
			continue
		item["taken"] = true
		(item["node"] as Node3D).visible = false
		_sfx("SZ_DD_treasure")
		tell(["gem", index])


func _touch_checkpoint() -> void:
	for point in _checks:
		var near := Vector2(float(point["x"]) - _x, float(point["z"]) - _z - _TOUCH_AT).length() <= _SAVE_REACH
		if near and not point["near"]:
			_respawn = Vector2(float(point["load_x"]), float(point["load_z"]))
			if point["win"]:
				_escape()
		point["near"] = near


func _drop() -> void:
	_set_mode("fall")
	_sfx("MG_sfx_vine_game_fall")
	tell(["fall"])


func _escape() -> void:
	_set_mode("win")
	_vx = 0.0
	if _z <= 13.0:
		_win_from = Vector3(_x, _y, _z)
	tell(["win", maxi(int(float(_bonus) + 0.8 * maxf(duration, 0.0)), 0)])


## enterVictory. A run to the elevator door, then a dance on the way in and until the end.
func _enter_elevator(delta: float) -> void:
	if _win_from == Vector3.INF:
		_win_from = Vector3(_x, _y, _z)
	_heading = -90.0
	_win_age += delta
	var front := Vector3(_exit_x, -1.98, 12.79)
	var inside := Vector3(_exit_x, 3.67, 12.79)
	var at := _win_from.lerp(front, clampf(_win_age / _RUN_IN, 0.0, 1.0))
	if _win_age > _RUN_IN:
		at = front.lerp(inside, clampf((_win_age - _RUN_IN) / 2.0, 0.0, 1.0))
	_x = at.x
	_y = at.y
	_z = at.z


func _put_toon(delta: float) -> void:
	_toon.position = _panda(_x, _y, _z)
	_toon.rotation_degrees = Vector3(-90.0, _heading, 0.0)
	_toon.scale = _size * _squash()
	if _mode == "hurt":
		_toon.pose_action("slip-backward", _hurt_pose())
		return
	if _mode == "squish" and _mode_age >= 1.1:
		_toon.pose_action("jump", minf(_mode_age - 0.9, _toon.action_length("jump")))
		return
	if _win_age > _RUN_IN:
		_toon.pose_action("victory", fposmod(_win_age - _RUN_IN, maxf(_toon.action_length("victory"), 0.1)))
		return
	# The original moves only the arms, so a running toon keeps running.
	if _shot_age >= 0.0 and _mode == "run" and _vx == 0.0:
		var frame := 48.0 + _shot_age * 24.0
		if frame > 58.0:
			frame = minf(107.0 + (frame - 58.0) * 2.0, 126.0)
		_toon.pose_action("water-gun", frame / 24.0)
		return
	_toon.release_pose()
	var speed := _SPEED if _win_age > 0.0 else _vx
	_toon.set_locomotion(absf(speed), false, not _grounded and _win_age <= 0.0, delta)


## Toon.enterSquish. Flat as paper, and back with a wobble.
func _squash() -> Vector3:
	if _mode != "squish":
		return Vector3.ONE
	var flat := Vector3(2.0, 2.0, 0.025)
	if _mode_age < 1.5:
		return Vector3.ONE.lerp(flat, minf(_mode_age / 0.1, 1.0))
	if _mode_age < 1.6:
		return flat.lerp(Vector3.ONE * 1.4, (_mode_age - 1.5) / 0.1)
	if _mode_age < 1.65:
		return Vector3.ONE * lerpf(1.4, 0.8, (_mode_age - 1.6) / 0.05)
	return Vector3.ONE * lerpf(0.8, 1.0, minf((_mode_age - 1.65) / 0.033, 1.0))


# --- blinking red ---------------------------------------------------------


func _blink(node: Node3D, span: float) -> void:
	if node == null:
		return
	_stop_blink(node)
	_blinks.append({"node": node, "age": 0.0, "span": span})


func _stop_blink(node: Node3D) -> void:
	for index in range(_blinks.size() - 1, -1, -1):
		if _blinks[index]["node"] == node:
			_glow(node, 0.0)
			_blinks.remove_at(index)


## Half a second to red and half a second back.
func _tick_blinks(delta: float) -> void:
	for index in range(_blinks.size() - 1, -1, -1):
		var row := _blinks[index]
		if not is_instance_valid(row["node"]):
			_blinks.remove_at(index)
			continue
		row["age"] = float(row["age"]) + delta
		if float(row["age"]) >= float(row["span"]):
			_stop_blink(row["node"])
		else:
			_glow(row["node"], pingpong(float(row["age"]) * 2.0, 1.0))


func _glow(node: Node3D, amount: float) -> void:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.name == "drop_shadow":
			continue
		if amount <= 0.01:
			mesh.material_overlay = null
			continue
		var red := mesh.material_overlay as StandardMaterial3D
		if red == null:
			red = StandardMaterial3D.new()
			red.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			red.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mesh.material_overlay = red
		red.albedo_color = Color(1.0, 0.0, 0.0, amount * 0.6)


func _sound(path: String, volume: float, from: float = 0.0) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	player.volume_db = linear_to_db(volume)
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play(from)


func _add_propeller(suit: Node3D) -> Node3D:
	var head := suit.find_child("joint_head", true, false) as Node3D
	if head == null:
		return null
	var packed := load("res://assets/cogs/props/propeller.glb") as PackedScene
	if packed == null:
		return null
	var propeller := packed.instantiate() as Node3D
	if propeller == null:
		return null
	propeller.name = "Propeller"
	head.add_child(propeller)
	propeller.scale = Vector3.ONE * 1.1
	return propeller


## The water grows out of the squirt gun to ten feet away, holds, and shrinks into the far end.
func _tick_sprays(delta: float) -> void:
	for index in range(_sprays.size() - 1, -1, -1):
		var row := _sprays[index]
		row["age"] = float(row["age"]) + delta
		var age := float(row["age"])
		if age < 0.0:
			continue
		if not row.has("mesh"):
			row["mesh"] = _aim_spray(row["actor"])
		var mesh := row["mesh"] as Node3D
		if mesh == null or age >= 0.335:
			if mesh != null:
				mesh.queue_free()
			_sprays.remove_at(index)
			continue
		var grow := minf(age / 0.15, 1.0)
		if age > 0.185:
			grow = 1.0 - (age - 0.185) / 0.15
			mesh.position.x = float(row["mesh_x"]) + float(mesh.get_meta("way")) * 10.0 * (1.0 - grow)
		else:
			row["mesh_x"] = mesh.position.x
		mesh.scale = Vector3.ONE * maxf(grow, 0.01) * 10.0 / 1.5


func _aim_spray(from: Variant) -> Node3D:
	if not is_instance_valid(from):
		return null
	var actor := from as ToonActor
	var mesh := _prop("res://assets/battle/props/spray.glb")
	if actor == null or mesh == null:
		return null
	add_child(mesh)
	var way := signf((actor.basis * Vector3(0.0, 1.0, 0.0)).x)
	mesh.position = actor.position + Vector3(way * 1.2, actor.clamped_height() * 0.55, 0.4)
	for gun in actor.find_children("SquirtGun", "", true, false):
		var nozzle := gun.find_child("joint_nozzle", true, false) as Node3D
		if nozzle != null and nozzle.is_visible_in_tree():
			mesh.global_position = nozzle.global_position
	# The water in the model points up.
	mesh.rotation.z = -way * PI * 0.5
	mesh.set_meta("way", way)
	return mesh


## setupPistol. Every toon holds a squirt gun for the whole game.
func _arm(actor: ToonActor) -> void:
	if actor.has_meta("armed"):
		return
	# A toon has a body for each distance, and each body has its own hand.
	for hand in actor.find_children("def_joint_right_hold", "", true, false):
		var gun := _prop("res://assets/battle/props/water-gun.glb")
		if gun == null:
			return
		actor.set_meta("armed", true)
		gun.name = "SquirtGun"
		hand.add_child(gun)
		gun.position = Vector3(0.28, 0.1, 0.08)
		gun.basis = Basis(Vector3.BACK, deg_to_rad(85.6)) * Basis(Vector3.RIGHT, deg_to_rad(-4.44)) * Basis(Vector3.UP, deg_to_rad(94.43))


func _face_suit(suit: Node3D, heading: float) -> void:
	# Street suits face +X at yaw -90. That is also this game's heading for running right.
	suit.rotation_degrees.y = heading


func _frame() -> void:
	var lead := sin(deg_to_rad(_heading)) * 2.0
	_camera.position = _panda(_x - lead, -53.0, 17.3)
	_camera.rotation = Vector3.ZERO
