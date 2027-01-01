extends "res://scenes/trolley/trolley_minigame.gd"

## Trolley Tracks. TravelGameId 100. The board, votes, and bonus beans follow
## TravelGameGlobals and DistributedTravelGame. The tunnel's game is queued
## for the next round. A solo ride starts that game. A party buys gags first.

const _TABLE := preload("res://assets/minigames/travel_turntable.glb")
const _CAR := preload("res://assets/minigames/travel_trolley.glb")
const _GROUND := preload("res://assets/minigames/travel_ground.glb")
const _ICONS := preload("res://assets/minigames/travel_icons.glb")
const _SKY := preload("res://scenes/sky/toontown_sky.gd")
const _PANEL := preload("res://scenes/trolley/tracks_panel.gd")
const _X := 60.0
const _Y := 15.0
const _PIECE := 22.0

var flat_score := true

var _which := 0
var _switch := 0
var _vote_round := 0
var _votes := ToonNet.TRACK_VOTES
var _index := 0
var _zero := 5
var _held := 0.0
var _phase := "intro"
var _phase_left := 3.0
var _sent := false
var _games: Dictionary = {}
var _goals: Dictionary = {}
var _tables: Array[Node3D] = []
var _car: Node3D
var _wheels: Array[Node3D] = []
var _keys: Array[Node3D] = []
var _wheel_rest: Array[float] = []
var _key_rest: Array[float] = []
var _from := 0
var _to := 0
var _from_pos := Vector3.ZERO
var _to_pos := Vector3.ZERO
var _yaw0 := 0.0
var _yaw1 := 0.0
var _move_time := 0.0
var _panel: _PANEL
var _riders: Array[ToonActor] = []
var _fly_from := Transform3D.IDENTITY


func _ready() -> void:
	title = "Trolley Tracks"
	instructions = "Click up or down to set your number of votes.  Click the vote button to cast it. Reach your secret goal to get bonus beans. Earn more votes by doing well in the other games."
	super._ready()


func begin() -> void:
	playing = true
	_phase = "intro"
	_phase_left = 3.0
	_sfx("SZ_trolley_away")


func _process(delta: float) -> void:
	if not playing or _over:
		return
	_play(delta)


func _build() -> void:
	var the_floor := get_node_or_null("StageFloor")
	if the_floor is Node3D:
		(the_floor as Node3D).visible = false
	if _hud != null:
		_hud.visible = false
	_SKY.ensure(self)
	add_child(_GROUND.instantiate())
	_which = shared_int(4)
	# Votes left over from the last Trolley Tracks, plus the ones the game in between earned.
	var purse: Dictionary = ToonNet.trolley_row().get("votes", {})
	_votes = int(purse.get(str(ToonNet.peer_id()), ToonNet.TRACK_VOTES))
	_deal()
	_lay_board()
	_plant_car()
	_aim_top()
	_build_ui()


func _deal() -> void:
	var layout := _layout(_which)
	var pool := _pool()
	var leaves: Array[int] = []
	for index in range(layout.size()):
		var info: Dictionary = layout[index]
		var links: Array = info["links"]
		if links.is_empty():
			leaves.append(index)
			if pool.is_empty():
				pool = _pool()
			var pick := shared_int(pool.size())
			_games[index] = pool[pick]
			pool.remove_at(pick)
	var open := leaves.duplicate()
	var party := _party()
	var times := maxi(int(ToonNet.trolley_row().get("track_round", 0)), 0) / 2 + 1
	for peer in party:
		if open.is_empty():
			break
		var pick := shared_int(open.size())
		var leaf: int = int(open[pick])
		open.remove_at(pick)
		var info: Dictionary = layout[leaf]
		# The second Trolley Tracks of a ride pays double, and the third pays triple.
		var beans := int(float(info["bonus"]) * 10.0 * float(party.size()) / 4.0 * float(times))
		_goals[peer] = {"switch": leaf, "beans": beans}


func _lay_board() -> void:
	var layout := _layout(_which)
	for index in range(layout.size()):
		var info: Dictionary = layout[index]
		var pos: Vector2 = info["pos"]
		var table := _only(_TABLE.instantiate(), "turntable1")
		table.position = _panda(pos.x, pos.y, 0.0)
		add_child(table)
		_tables.append(table)
		var links: Array = info["links"]
		var lift := 0.0
		for other in links:
			var next: Vector2 = (layout[int(other)] as Dictionary)["pos"]
			_lay_track(pos.x, pos.y, next.x, next.y, lift)
			lift += 0.005
		if links.is_empty():
			var covered := _lay_track(pos.x, pos.y, pos.x + _X, pos.y, 0.0)
			var tunnel := _only(_TABLE.instantiate(), "tunnel1")
			tunnel.position = _panda(pos.x + covered, pos.y, 0.0)
			add_child(tunnel)
			_plant_sign(int(_games.get(index, 0)), pos, pos.x + covered)
	var root: Vector2 = layout[0]["pos"]
	_lay_track(root.x - _X, root.y, root.x, root.y, 0.0)


func _lay_track(x1: float, y1: float, x2: float, y2: float, lift: float) -> float:
	var host := Node3D.new()
	host.position = _panda(x1, y1, 0.03 + lift)
	host.rotation.y = atan2(y2 - y1, x2 - x1)
	add_child(host)
	var length := Vector2(x2 - x1, y2 - y1).length()
	var covered := 0.0
	var remain := length
	while remain > _PIECE * 0.5:
		var piece := _only(_TABLE.instantiate(), "track_a2")
		piece.position = Vector3(covered, 0.0, 0.0)
		host.add_child(piece)
		remain -= _PIECE
		covered += _PIECE
	return covered


func _plant_sign(game_id: int, pos: Vector2, tunnel_x: float) -> void:
	var icon_name := _icon_name(game_id)
	if icon_name == "":
		return
	var upright := _only(_ICONS.instantiate(), icon_name)
	upright.position = _panda(tunnel_x, pos.y, 26.0)
	upright.rotation.y = deg_to_rad(-90.0)
	upright.scale = Vector3.ONE * 10.0
	add_child(upright)


## One picture out of the sheet that all of the sign models share.
func _sign_art(game_id: int) -> Texture2D:
	var model := _ICONS.instantiate()
	var found := _named(model, _icon_name(game_id))
	var art := AtlasTexture.new()
	if found != null:
		var mesh := (found if found is MeshInstance3D else found.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
		art.atlas = (mesh.get_active_material(0) as BaseMaterial3D).albedo_texture
		var corners: PackedVector2Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var area := Rect2(corners[0], Vector2.ZERO)
		for corner in corners:
			area = area.expand(corner)
		art.region = Rect2(area.position * art.atlas.get_size(), area.size * art.atlas.get_size())
	model.free()
	return art


func _plant_car() -> void:
	_car = _CAR.instantiate() as Node3D
	var root: Vector2 = _layout(_which)[0]["pos"]
	_car.position = _panda(root.x - _X, root.y, 0.0)
	_car.rotation.y = _car_yaw(0.0)
	add_child(_car)
	_collect(_car)
	var party := _party()
	for index in range(party.size()):
		var toon := ToonActor.new()
		_car.add_child(toon)
		var style := _style_of(party[index])
		if style != null:
			toon.show_style(style)
		toon.position = _panda(-4.0, -4.5 + index * 3.0, 2.8)
		toon.rotation.y = PI * 0.5
		_riders.append(toon)


func _collect(node: Node) -> void:
	if node.name == "front_wheels" or node.name == "back_wheels":
		var wheel := node as Node3D
		_wheels.append(wheel)
		_wheel_rest.append(wheel.rotation.z)
	elif node.name == "key":
		var key := node as Node3D
		_keys.append(key)
		_key_rest.append(key.rotation.z)
	for child in node.get_children():
		_collect(child)


func _play(delta: float) -> void:
	for toon: ToonActor in _riders:
		toon.pose_synced_loop("sit")
	_panel.phase = _phase
	_panel.seconds = ceili(maxf(_phase_left, 0.0))
	if _phase == "intro":
		_slide_in(delta)
	elif _phase == "choose":
		_choose(delta)
	elif _phase == "wait":
		_wait_result()
	elif _phase == "reveal":
		_reveal(delta)
	elif _phase == "move":
		_slide_switch(delta)
	elif _phase == "win":
		_drive_out(delta)


func _slide_in(delta: float) -> void:
	_phase_left -= delta
	var done := clampf(1.0 - _phase_left / 3.0, 0.0, 1.0)
	var root: Vector2 = _layout(_which)[0]["pos"]
	var start := _panda(root.x - _X, root.y, 0.0)
	var stop := _panda(root.x, root.y, 0.0)
	_car.position = start.lerp(stop, _ease(done))
	_car.rotation.y = _car_yaw(0.0)
	if _phase_left <= 0.0:
		_car.position = stop
		_sfx("SZ_trolley_bell")
		_open_vote()


func _open_vote() -> void:
	_phase = "choose"
	_phase_left = 15.0
	_sent = false
	_zero = _votes
	_index = _zero
	_aim_top()
	_paint_choice()


func _choose(delta: float) -> void:
	_phase_left -= delta
	_hold_scroll(delta)
	if _phase_left <= 0.0:
		_cast(0, 0)
		ToonNet.note_minigame("trackend", _vote_round)


func _cast(votes: int, direction: int) -> void:
	if _sent:
		return
	_sent = true
	var spent := clampi(votes, 0, _votes)
	var way := 0 if direction <= 0 else 1
	_votes -= spent
	_phase = "wait"
	ToonNet.note_minigame("track", (_vote_round << 16) + spent * 2 + way)


func _wait_result() -> void:
	var book := _track_book()
	if int(book.get("vote", -1)) != _vote_round:
		return
	_phase = "reveal"
	var party := _party()
	_phase_left = _PANEL.TURN_TIME * float(party.size() + 1)
	_panel.result = _result_text(book)
	_panel.reveal_age = 0.0
	_panel.ballots = _ballots(book)
	_face_car()


func _ballots(book: Dictionary) -> Array[Dictionary]:
	var peers: Array = book.get("peers", [])
	var counts: Array = book.get("counts", [])
	var dirs: Array = book.get("dirs", [])
	var party := _party()
	var rows: Array[Dictionary] = []
	for index in range(peers.size()):
		var seat := party.find(int(peers[index]))
		if seat < 0:
			continue
		rows.append({
			"at": ToonGui.above_head.bind(_riders[seat]),
			"peer": int(peers[index]),
			"name": _name_of(int(peers[index])),
			"votes": int(counts[index]) if index < counts.size() else 0,
			"way": int(dirs[index]) if index < dirs.size() else 0,
		})
	return rows


## Counts each toon's votes in turn, with a tick for every one, then says who won.
func _reveal(delta: float) -> void:
	var before := _panel.reveal_age
	_panel.reveal_age += delta
	var after := _panel.reveal_age
	for index in range(_panel.ballots.size()):
		var row: Dictionary = _panel.ballots[index]
		var start := index * _PANEL.TURN_TIME
		if int(row["votes"]) == 0:
			if before <= start and after > start:
				_sfx("MG_sfx_travel_game_square_no_vote_1")
		elif _panel.counted(index, after) > _panel.counted(index, before):
			_sfx("MG_sfx_travel_game_blue_arrow" if int(row["way"]) == 0 else "MG_sfx_travel_game_red_arrow")
		var told := _panel.ballots.size() * _PANEL.TURN_TIME
		if int(row["peer"]) == ToonNet.peer_id() and int(row["votes"]) > 0 and before < told and after >= told:
			var won := int(row["way"]) == int(_track_book().get("dir", 0))
			_sfx("MG_sfx_travel_game_win_vote" if won else "MG_sfx_travel_game_lose_vote")
	_phase_left -= delta
	if _phase_left <= 0.0:
		_begin_move()


func _begin_move() -> void:
	var book := _track_book()
	var direction := int(book.get("dir", 0))
	var info := _info(_switch)
	var links: Array = info["links"]
	if links.is_empty():
		_begin_win()
		return
	_from = _switch
	_to = int(links[clampi(direction, 0, links.size() - 1)])
	_from_pos = _car.position
	var dest: Vector2 = _info(_to)["pos"]
	_to_pos = _panda(dest.x, dest.y, 0.0)
	_yaw0 = _car.rotation.y
	_yaw1 = _car_yaw(_angle(_from, _to))
	_move_time = 0.0
	_phase = "move"
	_sfx("MG_sfx_travel_game_turntble_rotate_2", 0.5)
	_sfx("SZ_trolley_bell")


func _slide_switch(delta: float) -> void:
	_move_time += delta
	var t := _move_time
	if t < 1.0:
		var u := _ease(t)
		_car.rotation.y = lerp_angle(_yaw0, _yaw1, u)
		_set_table(_from, u)
		_set_table(_to, u)
	elif t < 4.0:
		var u := _ease((t - 1.0) / 3.0)
		_car.position = _from_pos.lerp(_to_pos, u)
		_car.rotation.y = _yaw1
		_spin(u)
		if t - delta < 1.0:
			_sfx("SZ_trolley_away")
	else:
		var u := _ease(clampf((t - 4.0) / 1.0, 0.0, 1.0))
		_car.rotation.y = lerp_angle(_yaw1, _car_yaw(0.0), u)
		_set_table(_from, 1.0 - u)
		_set_table(_to, 1.0 - u)
		if t - delta < 4.0:
			_fly_from = _camera.transform
		_aim_top()
		_camera.transform = _fly_from.interpolate_with(_camera.transform, clampf((t - 4.0) * (t - 4.0), 0.0, 1.0))
	if t < 4.0:
		_camera.look_at(_car.global_position + Vector3(0.0, 7.5, 0.0), Vector3.UP)
	if t >= 5.0:
		_car.position = _to_pos
		_car.rotation.y = _car_yaw(0.0)
		_set_table(_from, 0.0)
		_set_table(_to, 0.0)
		_switch = _to
		_vote_round += 1
		_sfx("SZ_trolley_bell")
		if (_info(_switch)["links"] as Array).is_empty():
			_begin_win()
		else:
			_open_vote()


func _begin_win() -> void:
	_phase = "win"
	_phase_left = 8.0
	_aim_top()
	_score_arrival()
	var leaf: Vector2 = _info(_switch)["pos"]
	_from_pos = _car.position
	_to_pos = _panda(leaf.x + _X + 20.0, leaf.y, 0.0)
	_sfx("SZ_trolley_bell")
	var next_id := int(_games.get(_switch, 0))
	if next_id > 0:
		_RIDE.follow_id = next_id
		ToonNet.note_minigame("tracknext", next_id)
	_panel.notice = "Up next, the %s trolley game." % _game_name(next_id)
	if party_size() > 1 and riders_left().size() < 2:
		_panel.notice = "Only 1 player left. Going to Goofy's Gag Shop."
	_panel.notice += _bonus_line()


func _score_arrival() -> void:
	var mine: Dictionary = _goals.get(ToonNet.peer_id(), {})
	var mine_switch := int(mine.get("switch", -1))
	var mine_beans := int(mine.get("beans", 0))
	var someone := false
	for key in _goals.keys():
		var card: Dictionary = _goals[key]
		if int(card.get("switch", -1)) == _switch:
			someone = true
	if not someone:
		score = 1
		_sfx("MG_sfx_travel_game_no_bonus")
	elif mine_switch == _switch:
		score = mine_beans
		for index in range(_panel.signs.size()):
			if int(_panel.signs[index]["beans"]) > 0:
				_panel.won_sign = index
		_sfx("MG_sfx_travel_game_bonus")
	else:
		score = 0
		_sfx("MG_sfx_travel_game_no_bonus_2")


func _bonus_line() -> String:
	var hit := ""
	for key in _goals.keys():
		var card: Dictionary = _goals[key]
		if int(card.get("switch", -1)) == _switch:
			hit = "%s got a bonus of %s jellybeans!" % [_name_of(int(key)), str(int(card.get("beans", 0)))]
	if hit == "":
		return "\n\nNo one reached their secret goal.  Everyone gets 1 jellybean."
	return "\n\n" + hit


func _drive_out(delta: float) -> void:
	_phase_left -= delta
	var u := _ease(clampf(1.0 - _phase_left / 8.0, 0.0, 1.0) / 0.375)
	_car.position = _from_pos.lerp(_to_pos, u)
	_car.rotation.y = _car_yaw(0.0)
	if _phase_left < 5.0 and _phase_left + delta >= 5.0:
		_sfx("SZ_trolley_away")
	if _phase_left <= 0.0:
		_end()


func _result_text(book: Dictionary) -> String:
	var counts: Array = book.get("counts", [])
	var dirs: Array = book.get("dirs", [])
	var totals := [0, 0]
	for index in range(counts.size()):
		totals[int(dirs[index])] += int(counts[index])
	var go := int(book.get("dir", 0))
	var reason := int(book.get("reason", 0))
	if reason == 2:
		return "The trolley is randomly moving %s." % _dir_word(go)
	var ahead: int = int(totals[go]) - int(totals[1 - go])
	return "The trolley is moving %s, winning by %d vote%s." % [_dir_word(go), ahead, "" if ahead == 1 else "s"]


func _track_book() -> Dictionary:
	var state := ToonNet.minigame_state()
	var book: Variant = state.get("tracks", {})
	if book is Dictionary:
		return book
	return {}


var _stick_pushed := false


func _unhandled_input(event: InputEvent) -> void:
	if _phase != "choose" or _sent:
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_UP:
			_nudge(-1)
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_nudge(1)
		return
	if event is InputEventJoypadButton:
		if Keybinds.event_is(event, "forward"):
			_nudge(-1)
		elif Keybinds.event_is(event, "back"):
			_nudge(1)
		elif Keybinds.event_is(event, "jump"):
			_cast(_choice_votes(), _choice_dir())
	elif event is InputEventJoypadMotion and (event as InputEventJoypadMotion).axis == JOY_AXIS_LEFT_Y:
		# One push of the stick is one step.
		var push := (event as InputEventJoypadMotion).axis_value
		if absf(push) > 0.6 and not _stick_pushed:
			_nudge(1 if push > 0.0 else -1)
		_stick_pushed = absf(push) > (0.3 if _stick_pushed else 0.6)
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if Keybinds.matches(event, "forward") or (key.keycode == KEY_UP and Keybinds.spare(KEY_UP, "forward")):
		_nudge(-1)
	elif Keybinds.matches(event, "back") or (key.keycode == KEY_DOWN and Keybinds.spare(KEY_DOWN, "back")):
		_nudge(1)
	elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		_cast(_choice_votes(), _choice_dir())


func _nudge(step: int) -> void:
	var last := _votes * 2
	_index = clampi(_index + step, 0, last)
	_paint_choice()


## Holding an arrow keeps counting, and speeds up. A good game can earn a lot of votes.
func _hold_scroll(delta: float) -> void:
	var step := int(_panel.down_arrow.button_pressed) - int(_panel.up_arrow.button_pressed)
	if step == 0:
		_held = 0.0
		return
	var before := _held
	_held += delta
	var pace := 8.0 + maxf(_held - 1.0, 0.0) * 40.0
	var turns := floori(maxf(_held - 0.4, 0.0) * pace) - floori(maxf(before - 0.4, 0.0) * pace)
	if turns > 0:
		_nudge(step * mini(turns, 12))


func _paint_choice() -> void:
	_panel.votes_left = _votes
	_panel.pick = _index - _zero
	_panel.up_arrow.disabled = _index <= 0
	_panel.down_arrow.disabled = _index >= _votes * 2


func _choice_votes() -> int:
	return absi(_index - _zero)


func _choice_dir() -> int:
	return 1 if _index > _zero else 0


func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_panel = _PANEL.new()
	_panel.camera = _camera
	_panel.nudged.connect(_nudge)
	_panel.voted.connect(func() -> void: _cast(_choice_votes(), _choice_dir()))
	layer.add_child(_panel)
	var mine: Dictionary = _goals.get(ToonNet.peer_id(), {})
	var layout := _layout(_which)
	for index: int in _games:
		var pos: Vector2 = layout[index]["pos"]
		_panel.signs.append({
			"at": _panda(pos.x, pos.y, 0.0),
			"icon": _sign_art(int(_games[index])),
			"name": _game_name(int(_games[index])),
			"beans": int(mine.get("beans", 0)) if int(mine.get("switch", -1)) == index else 0,
		})
	_paint_choice()


func _aim_top() -> void:
	# cameraTopView is (100, -20, 280) with HPR (0, -89, 0). Positive pitch looks up.
	_camera.position = _panda(100.0, -20.0, 280.0)
	_camera.rotation = Vector3(deg_to_rad(-89.0), 0.0, 0.0)
	_camera.fov = 52.0


func _face_car() -> void:
	_camera.global_position = _car.global_position + Vector3(0.0, 7.5, 25.0)
	_camera.look_at(_car.global_position + Vector3(0.0, 7.5, 0.0), Vector3.UP)


func _set_table(index: int, amount: float) -> void:
	if index < 0 or index >= _tables.size():
		return
	_tables[index].rotation.y = _angle(_from, _to) * amount


func _spin(u: float) -> void:
	var dist := _from_pos.distance_to(_to_pos)
	var wheel := u * dist / 0.95
	var key_turn := u * deg_to_rad(1080.0)
	for index in range(_wheels.size()):
		_wheels[index].rotation.z = _wheel_rest[index] + wheel
	for index in range(_keys.size()):
		_keys[index].rotation.z = _key_rest[index] + key_turn


func _angle(a: int, b: int) -> float:
	var start: Vector2 = _info(a)["pos"]
	var stop: Vector2 = _info(b)["pos"]
	return atan2(stop.y - start.y, stop.x - start.x)


func _car_yaw(angle: float) -> float:
	return angle + PI * 0.5


func _info(index: int) -> Dictionary:
	return _layout(_which)[index]


func _ease(t: float) -> float:
	var u := clampf(t, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _party() -> Array[int]:
	var ids: Array[int] = []
	for card in _RIDE.riders:
		if card is Dictionary:
			var peer := int((card as Dictionary).get("peer", 0))
			if peer > 0 and not ids.has(peer):
				ids.append(peer)
	if ids.is_empty():
		ids.append(ToonNet.peer_id())
	ids.sort()
	return ids


func _name_of(peer: int) -> String:
	for card in _RIDE.riders:
		if card is Dictionary and int((card as Dictionary).get("peer", -1)) == peer:
			var called := String((card as Dictionary).get("name", ""))
			if called != "":
				return called
	return "A Toon"


func _pool() -> Array[int]:
	var count := maxi(_party().size(), 1)
	var source: Array[int] = [2, 5, 6, 7, 8, 9, 10, 11, 12, 14, 15, 16]
	if count == 2:
		source = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]
	elif count >= 3:
		source = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]
	var pool: Array[int] = []
	for game_id in source:
		pool.append(game_id)
	return pool


func _only(node: Node, keep: String) -> Node3D:
	var keeper := _named(node, keep)
	_hide_meshes(node, keeper)
	return node as Node3D


func _named(node: Node, wanted: String) -> Node:
	if String(node.name) == wanted:
		return node
	for child in node.get_children():
		var found := _named(child, wanted)
		if found != null:
			return found
	return null


func _hide_meshes(node: Node, keeper: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		mesh.visible = keeper != null and (node == keeper or keeper.is_ancestor_of(node))
	for child in node.get_children():
		_hide_meshes(child, keeper)


func _style_of(peer: int) -> ToonStyle:
	if peer == ToonNet.peer_id():
		return ToonRoster.selected_style()
	for card in _RIDE.riders:
		if card is Dictionary and int((card as Dictionary).get("peer", -1)) == peer:
			var raw: Variant = (card as Dictionary).get("style", {})
			if raw is Dictionary and not (raw as Dictionary).is_empty():
				return ToonStyle.from_dict(raw)
	return null


func _icon_name(game_id: int) -> String:
	match game_id:
		1:
			return "mg_trolley_sign_race"
		2:
			return "mg_trolley_sign_cannon"
		3:
			return "mg_trolley_sign_tag"
		4:
			return "mg_trolley_sign_minnie"
		5:
			return "mg_trolley_sign_ring"
		6:
			return "mg_trolley_sign_maze"
		7:
			return "mg_trolley_sign_tugawar"
		8:
			return "mg_trolley_sign_catch"
		9:
			return "mg_trolley_sign_dive"
		10:
			return "mg_trolley_sign_umbrella"
		11:
			return "mg_trolley_sign_card"
		12:
			return "mg_trolley_sign_vine"
		13:
			return "mg_trolley_sign_ice"
		14:
			return "mg_trolley_sign_theif"
		15:
			return "mg_trolley_sign_2d"
		16:
			return "mg_trolley_sign_photo"
		_:
			return ""


func _game_name(game_id: int) -> String:
	match game_id:
		1:
			return "Race Game"
		2:
			return "Cannon Game"
		3:
			return "Tag Game"
		4:
			return "Match Minnie"
		5:
			return "Ring Game"
		6:
			return "Maze Game"
		7:
			return "Tug of War"
		8:
			return "Catching Game"
		9:
			return "Treasure Dive"
		10:
			return "Toon Slingshot"
		11:
			return "Memory Game"
		12:
			return "Jungle Vines"
		13:
			return "Ice Slide"
		14:
			return "Cog Thief"
		15:
			return "Toon Escape"
		16:
			return "Photo Fun"
		_:
			return "Trolley Game"


func _dir_word(direction: int) -> String:
	return "UP" if direction == 0 else "DOWN"


func _spot(links: Array, x: float, y: float, bonus: int = 0) -> Dictionary:
	return {"links": links, "pos": Vector2(x, y), "bonus": bonus}


func _layout(index: int) -> Dictionary:
	if index == 1:
		return {
			0: _spot([1, 2], 0, 0),
			1: _spot([3, 4], _X, 3 * _Y),
			2: _spot([5, 6], _X, -3 * _Y),
			3: _spot([7, 8], 2 * _X, 4 * _Y),
			4: _spot([8, 9], 2 * _X, 2 * _Y),
			5: _spot([10, 11], 2 * _X, -2 * _Y),
			6: _spot([11, 12], 2 * _X, -4 * _Y),
			7: _spot([], 3 * _X, 5 * _Y, 2),
			8: _spot([], 3 * _X, 3 * _Y, 1),
			9: _spot([], 3 * _X, _Y, 2),
			10: _spot([], 3 * _X, -_Y, 2),
			11: _spot([], 3 * _X, -3 * _Y, 1),
			12: _spot([], 3 * _X, -5 * _Y, 2),
		}
	if index == 2:
		return {
			0: _spot([1, 2], 0, 0),
			1: _spot([3, 4], _X, 3 * _Y),
			2: _spot([5, 6], _X, -3 * _Y),
			3: _spot([7, 8], 2 * _X, 4 * _Y),
			4: _spot([8, 9], 2 * _X, 2 * _Y),
			5: _spot([9, 10], 2 * _X, 0),
			6: _spot([11, 12], 2 * _X, -4 * _Y),
			7: _spot([], 3 * _X, 5 * _Y, 2),
			8: _spot([], 3 * _X, 3 * _Y, 1),
			9: _spot([], 3 * _X, _Y, 1),
			10: _spot([], 3 * _X, -_Y, 2),
			11: _spot([], 3 * _X, -3 * _Y, 2),
			12: _spot([], 3 * _X, -5 * _Y, 2),
		}
	if index == 3:
		return {
			0: _spot([1, 2], 0, 0),
			1: _spot([3, 4], _X, 2 * _Y),
			2: _spot([5, 6], _X, -3 * _Y),
			3: _spot([7, 8], 2 * _X, 4 * _Y),
			4: _spot([9, 10], 2 * _X, 0),
			5: _spot([10, 11], 2 * _X, -2 * _Y),
			6: _spot([11, 12], 2 * _X, -4 * _Y),
			7: _spot([], 3 * _X, 5 * _Y, 2),
			8: _spot([], 3 * _X, 3 * _Y, 2),
			9: _spot([], 3 * _X, _Y, 2),
			10: _spot([], 3 * _X, -_Y, 1),
			11: _spot([], 3 * _X, -3 * _Y, 1),
			12: _spot([], 3 * _X, -5 * _Y, 2),
		}
	return {
		0: _spot([1, 2], 0, 0),
		1: _spot([3, 4], _X, 2 * _Y),
		2: _spot([4, 5], _X, -2 * _Y),
		3: _spot([6, 7], 2 * _X, 4 * _Y),
		4: _spot([8, 9], 2 * _X, 0),
		5: _spot([10, 11], 2 * _X, -4 * _Y),
		6: _spot([], 3 * _X, 5 * _Y, 2),
		7: _spot([], 3 * _X, 3 * _Y, 2),
		8: _spot([], 3 * _X, _Y, 1),
		9: _spot([], 3 * _X, -_Y, 1),
		10: _spot([], 3 * _X, -3 * _Y, 2),
		11: _spot([], 3 * _X, -5 * _Y, 2),
	}
