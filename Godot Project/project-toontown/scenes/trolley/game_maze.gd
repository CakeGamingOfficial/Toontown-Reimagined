extends "res://scenes/trolley/trolley_minigame.gd"

## Maze Game. The maze grows with the group. Each toon scores the treasures it reaches first,
## and everyone gets a bonus when the whole maze is cleared. A Cog sends a toon flying.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _DATA := "res://assets/minigames/maze_1player.json"
const _TOON_SPEED := 8.0
const _TICKS := 256.0
## Ticks each Cog takes to cross one cell, by playground and then by group size. MazeSuit gets
## one slow and one fast set. The first three playgrounds use the gentler slow set.
const _SLOW := {
	2000: [[128, 65], [128, 78, 66, 64], [128, 88, 73, 67, 64, 64], [128, 94, 79, 71, 67, 65, 64, 64]],
	1000: [[110, 59], [110, 70, 60, 58], [110, 78, 66, 61, 59, 58], [110, 84, 72, 65, 61, 59, 58, 58]],
	5000: [[96, 55], [96, 64, 56, 54], [96, 71, 61, 56, 54, 54], [96, 76, 65, 59, 56, 55, 54, 54]],
	4000: [[86, 58], [86, 71, 61, 53], [86, 76, 68, 62, 56, 52], [86, 78, 72, 67, 62, 58, 54, 51]],
	3000: [[78, 54], [78, 65, 56, 49], [78, 69, 62, 57, 52, 48], [78, 71, 66, 61, 57, 54, 51, 48]],
	9000: [[71, 50], [71, 60, 52, 46], [71, 64, 58, 53, 49, 45], [71, 65, 61, 57, 53, 50, 47, 45]],
}
const _FAST := {
	2000: [[62, 42], [63, 61, 54, 42], [63, 63, 61, 56, 50, 42], [63, 63, 62, 60, 57, 53, 48, 42]],
	1000: [[57, 40], [58, 56, 50, 40], [58, 58, 56, 52, 46, 40], [58, 58, 57, 56, 53, 49, 45, 40]],
	5000: [[53, 37], [54, 52, 46, 37], [54, 53, 52, 48, 43, 37], [54, 54, 53, 51, 49, 46, 42, 37]],
	4000: [[49, 35], [50, 48, 43, 35], [50, 49, 48, 45, 41, 35], [50, 50, 49, 48, 46, 43, 39, 35]],
	3000: [[46, 33], [47, 45, 41, 33], [47, 46, 45, 42, 38, 33], [47, 46, 46, 45, 43, 40, 37, 33]],
	9000: [[43, 32], [44, 42, 38, 32], [44, 43, 42, 40, 36, 32], [44, 44, 43, 42, 40, 38, 35, 32]],
}
const _TURN_AROUND_HOODS: Array[int] = [4000, 3000, 9000]
const _STARTS: Array[Vector2] = [
	Vector2(0.25, 0.25), Vector2(0.75, 0.75), Vector2(0.25, 0.75), Vector2(0.75, 0.25),
	Vector2(0.2, 0.5), Vector2(0.8, 0.5), Vector2(0.5, 0.2), Vector2(0.5, 0.8),
	Vector2(0.33, 0.0), Vector2(0.66, 0.0), Vector2(0.33, 1.0), Vector2(0.66, 1.0),
	Vector2(0.0, 0.33), Vector2(0.0, 0.66), Vector2(1.0, 0.33), Vector2(1.0, 0.66),
]
## How far a toon keeps from the walls, and how close is a touch.
const _WALL_GAP := 1.0
const _COG_TOUCH := 3.4
const _GEM_TOUCH := 2.1
## A hit toon goes up at 50 and falls at 32, so it is in the air this long and gets this high.
const _FLY_TIME := 3.125
const _FLY_TOP := 39.0625
const _FINALE := 2.0
const _GATES: Array[Vector2] = [Vector2(0, 3), Vector2(0, -3), Vector2(3, 0), Vector2(-3, 0)]
const _GATE_HEADINGS: Array[float] = [0.0, 180.0, 270.0, 90.0]
const _HEADINGS: Array[float] = [0.0, 180.0, 90.0, 270.0]
const _FINALE_SPOTS: Array[Array] = [
	[Vector2(0.0, -0.05)],
	[Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
	[Vector2(0.0, 0.6), Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
	[Vector2(-0.5, 0.6), Vector2(0.5, 0.6), Vector2(-0.5, -0.05), Vector2(0.5, -0.05)],
]
const _OPPOSITE: Array[int] = [1, 0, 3, 2]
var _width := 0
var _height := 0
var _origin_x := 0
var _origin_y := 0
var _cell := 2.0
var _table: Array = []
var _mx := 0.0
var _my := 0.0
var _treasures: Array[Node3D] = []
## Which rider got each treasure, by treasure number.
var _taken: Dictionary[int, int] = {}
var _points: Array[int] = [0, 0, 0, 0]
var _cards: Array[MinigameBoard] = []
var _cogs: Array[Dictionary] = []
var _clock := 0.0
var _facing := 180.0
## The toons in the air, by peer.
var _flights: Dictionary[int, Dictionary] = {}
var _finale := -1.0
var _bar: Control
var _bar_zoom := 0.0
var _players := 1
var _seat := 0


func _init() -> void:
	title = "Maze Game"
	instructions = "Collect the treasures. Try to get them all, but look out for the Cogs! Clear the whole maze for a Perfect bonus!"
	duration = 60.0
	_players = clampi(int(_RIDE.players), 1, 4)
	_seat = clampi(party_index(), 0, 3)


func _build() -> void:
	var map_name := "maze_%dplayer" % _players
	var data_path := "res://assets/minigames/%s.json" % map_name
	if _players == 1 or not FileAccess.file_exists(data_path):
		map_name = "maze_1player"
		data_path = _DATA
	_show("res://assets/minigames/%s.glb" % map_name)
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(data_path))
	if parsed is Dictionary:
		var info: Dictionary = parsed
		_width = int(info["width"])
		_height = int(info["height"])
		_origin_x = int(info["originX"])
		_origin_y = int(info["originY"])
		_cell = float(info["cell"])
		_table = info["collision"]
		for spot in info["treasures"]:
			var point: Array = spot
			var gem := _spawn("res://assets/minigames/mickey.glb", float(point[0]), float(point[1]), 1.0)
			if gem == null:
				gem = _ball(0.35, Color(1, 0.85, 0.1))
				add_child(gem)
				gem.position = _panda(float(point[0]), float(point[1]), 1.0)
			_treasures.append(gem)
	var gates: Array[int] = [0, 1, 2, 3]
	shared_shuffle(gates)
	if _players > 1:
		var gate := gates[_seat]
		_mx = _GATES[gate].x
		_my = _GATES[gate].y
		_facing = _GATE_HEADINGS[gate]
	_make_toon(_panda(_mx, _my, 0.0))
	_toon.rotation_degrees.y = _facing
	# The others are placed first each frame, so a flight can then be drawn over that.
	_remotes.process_priority = -1
	# Your own name would only cover the treasures under you.
	_tags.release(_toon)
	_place_cogs()
	_aim(_mx, _my - 19.0, 45.0, _mx, _my, 1.0)
	_make_status()
	show_board("maze")
	_deal_cards()


func begin() -> void:
	super.begin()
	_bar.visible = true
	for card in _cards:
		card.visible = true


func _play(delta: float) -> void:
	var me := ToonNet.peer_id()
	if _finale >= 0.0:
		_finale -= delta
		if _finale < 0.0:
			super._end()
			return
		_toon.set_locomotion(0.0, false, false, delta)
	elif _flights.has(me):
		_toon.set_locomotion(0.0, true, false, delta)
	else:
		_walk(delta)
	_fly(delta)
	if _finale >= 0.0:
		return
	_walk_cogs(delta)
	if not _flights.has(me):
		_aim(_mx, _my - 19.0, 45.0, _mx, _my, 1.0)
		_collect()
		_bump_cogs()


func _walk(delta: float) -> void:
	var move := _stick()
	if move.length() > 0.1:
		move = move.normalized()
		var step := minf(_TOON_SPEED * delta, _cell * 0.5)
		var next := _slide(Vector2(_mx, _my), move * step)
		_mx = next.x
		_my = next.y
		var wanted := rad_to_deg(atan2(-move.x, move.y))
		var turn := rad_to_deg(angle_difference(deg_to_rad(_facing), deg_to_rad(wanted)))
		_facing += clampf(turn, -900.0 * delta, 900.0 * delta)
		_toon.rotation_degrees.y = _facing
	# Speed 8 is a walk. set_locomotion plays the run above a tiny threshold,
	# so the walk cycle is requested with the turning flag instead.
	_toon.set_locomotion(0.0, move.length() > 0.1, false, delta)
	_toon.position = _panda(_mx, _my, 0.0)


## Stops a step just short of a wall and lets the rest of it slide along.
func _slide(from: Vector2, step: Vector2) -> Vector2:
	var tile := _tile_at(from)
	var reach := Vector2(_WALL_GAP if step.x >= 0.0 else -_WALL_GAP, _WALL_GAP if step.y >= 0.0 else -_WALL_GAP)
	var ahead := _tile_at(from + Vector2(step.x + reach.x, 0.0))
	if ahead.x != tile.x and _solid_cell(ahead.x, ahead.y):
		step.x = _flush(tile.x, ahead.x, _origin_x) - from.x
	ahead = _tile_at(from + Vector2(0.0, step.y + reach.y))
	if ahead.y != tile.y and _solid_cell(ahead.x, ahead.y):
		step.y = _flush(tile.y, ahead.y, _origin_y) - from.y
	# Both ways can be clear while the corner between them is not.
	ahead = _tile_at(from + step + reach)
	if _solid_cell(ahead.x, ahead.y):
		var flush := Vector2(_flush(tile.x, ahead.x, _origin_x), _flush(tile.y, ahead.y, _origin_y)) - from
		if absf(flush.x) < absf(flush.y):
			step.x = flush.x
		else:
			step.y = flush.y
	return from + step


func _flush(tile: int, next: int, center: int) -> float:
	if next > tile:
		return float(next - center) * _cell - 0.01 - _WALL_GAP
	return float(tile - center) * _cell + _WALL_GAP


func _tile_at(spot: Vector2) -> Vector2i:
	return Vector2i(floori(spot.x / _cell + float(_origin_x)), floori(spot.y / _cell + float(_origin_y)))


func _flat_gap(node: Node3D) -> float:
	return panda_of(node).distance_to(Vector2(_mx, _my))


func _collect() -> void:
	for index in _treasures.size():
		var gem := _treasures[index]
		if not gem.visible or _flat_gap(gem) > _GEM_TOUCH:
			continue
		gem.visible = false
		_sfx("MG_maze_pickup")
		tell(["gem", index])


func _heard(peer: int, note: Array) -> void:
	match String(note[0]):
		"gem":
			_score_gem(peer, int(note[1]))
		"hit":
			if peer != ToonNet.peer_id():
				_launch(peer, note[1], note[2], int(note[3]), int(note[4]))


## The first toon to say it has a treasure gets the point.
func _score_gem(peer: int, index: int) -> void:
	if index < 0 or index >= _treasures.size() or _taken.has(index):
		return
	_taken[index] = peer
	_treasures[index].visible = false
	for seat in _players:
		if party_peer(seat) == peer:
			_points[seat] += 1
			_cards[seat].sync(_points[seat])
	if peer == ToonNet.peer_id():
		score += 1
	_bar.queue_redraw()
	if _cleared():
		_end()


func _cleared() -> bool:
	return not _treasures.is_empty() and _taken.size() >= _treasures.size()


func _bump_cogs() -> void:
	for cog in _cogs:
		if _flat_gap(cog["node"]) > _COG_TOUCH:
			continue
		var tile := Vector2i(randi_range(2, _width - 1), randi_range(2, _height - 1))
		while not _suit_walkable(tile.x, tile.y, []):
			tile = Vector2i(randi_range(2, _width - 1), randi_range(2, _height - 1))
		var from := Vector2(_mx, _my)
		var to := _tile_world(tile.x, tile.y)
		var spins := randi_range(1, 7) * (1 if randi() % 2 == 0 else -1)
		var flips := randi_range(1, 2) * (1 if randi() % 2 == 0 else -1)
		tell(["hit", from, to, spins, flips])
		_launch(ToonNet.peer_id(), from, to, spins, flips)
		return


func _launch(peer: int, from: Vector2, to: Vector2, spins: int, flips: int) -> void:
	var actor := _toon if peer == ToonNet.peer_id() else _remotes.actor_for(peer)
	if actor == null:
		return
	if _flights.has(peer):
		_land(peer)
	_sfx("MG_Tag_C")
	var shadow: MeshInstance3D = null
	for found in actor.find_children("drop_shadow", "MeshInstance3D", true, false):
		var under := found as MeshInstance3D
		if shadow == null and under.is_visible_in_tree():
			shadow = under.duplicate() as MeshInstance3D
			add_child(shadow)
			shadow.global_transform = under.global_transform
		under.visible = false
	_flights[peer] = {
		"actor": actor, "from": from, "to": to, "spins": spins, "flips": flips,
		"age": 0.0, "whizzed": false, "shadow": shadow, "stance": actor.basis,
	}


## Carries every toon in the air along its arc, tumbling about its middle.
func _fly(delta: float) -> void:
	for peer: int in _flights.keys():
		var flight := _flights[peer]
		if not is_instance_valid(flight["actor"]):
			_land(peer)
			continue
		var age := float(flight["age"]) + delta
		flight["age"] = age
		if age >= _FLY_TIME:
			_land(peer)
			continue
		if age >= _FLY_TIME * 2.0 / 3.0 and not flight["whizzed"]:
			flight["whizzed"] = true
			_sfx("MG_cannon_whizz")
		var along := age / _FLY_TIME
		var spot := (flight["from"] as Vector2).lerp(flight["to"], along)
		var rise := 50.0 * age - 16.0 * age * age
		var actor := flight["actor"] as ToonActor
		var stance: Basis = flight["stance"]
		var middle := Vector3(0.0, 0.0, actor.clamped_height() * 0.5)
		var tumble := Basis(Vector3.RIGHT, along * TAU * float(flight["flips"])) * Basis(Vector3.BACK, along * TAU * float(flight["spins"]))
		actor.transform = Transform3D(stance * tumble, _panda(spot.x, spot.y, rise) + stance * (middle - tumble * middle))
		var shadow := flight["shadow"] as MeshInstance3D
		if shadow != null:
			shadow.position = _panda(spot.x, spot.y, 0.05)
		if actor == _toon:
			_mx = spot.x
			_my = spot.y
			# The camera drops toward the toon as it rises.
			var high := rise / _FLY_TOP
			_aim(_mx, _my - lerpf(19.0, 19.0 * 0.3, high), lerpf(45.0, _FLY_TOP * 1.3, high), _mx, _my, maxf(rise, 1.0))


func _land(peer: int) -> void:
	var flight := _flights[peer]
	_flights.erase(peer)
	var shadow := flight["shadow"] as MeshInstance3D
	if shadow != null:
		shadow.queue_free()
	if not is_instance_valid(flight["actor"]):
		return
	var actor := flight["actor"] as ToonActor
	for under in actor.find_children("drop_shadow", "MeshInstance3D", true, false):
		(under as MeshInstance3D).visible = true
	var spot: Vector2 = flight["to"]
	actor.transform = Transform3D(flight["stance"], _panda(spot.x, spot.y, 0.0))
	if actor == _toon:
		_mx = spot.x
		_my = spot.y
		_aim(_mx, _my - 19.0, 45.0, _mx, _my, 1.0)


## The scores fill the screen for a moment before the game ends.
func _end() -> void:
	if _finale >= 0.0 or _over:
		return
	_finale = _FINALE
	_hold_clock = true
	duration = 1.0
	_clock_face.visible = false
	var spots: Array = _FINALE_SPOTS[_players - 1]
	for seat in _players:
		_cards[seat].present(spots[seat], 0.5)
	var tween := create_tween()
	tween.tween_method(func(along: float) -> void:
		_bar_zoom = smoothstep(0.0, 1.0, along)
		_layout_status()
	, 0.0, 1.0, 0.5)


func _process(delta: float) -> void:
	super._process(delta)
	# Someone else can still claim the last treasure while the scores show.
	perfect_run = _cleared()
	payout = maxf(1.0, float(score) / 12.0) + (8.0 if _cleared() else 0.0)


## A score card for every rider, down the right side.
func _deal_cards() -> void:
	for seat in _players:
		var card := _board
		if seat != _seat:
			card = MinigameBoard.new()
			var rider: Dictionary = _RIDE.riders[seat] if seat < _RIDE.riders.size() else {}
			var look: Variant = rider.get("style", {})
			if look is Dictionary and not (look as Dictionary).is_empty():
				card.who = ToonStyle.from_dict(look)
			card.who_name = party_name(seat)
			var state := ToonNet.latest("toon:%d" % party_peer(seat))
			card.who_laff = Vector2i(int(state.get("hp", 15)), int(state.get("max_hp", 15)))
			_board.get_parent().add_child(card)
			card.visible = false
			card.open("maze")
		card.move_to(Vector2(1.12, 0.5 - 0.28 * float(seat)))
		_cards.append(card)


func _make_status() -> void:
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.visible = false
	_bar.draw.connect(_draw_bar)
	_hud.get_parent().add_child(_bar)
	_layout_status()


func _on_view_resized() -> void:
	super._on_view_resized()
	_layout_status()


func _layout_status() -> void:
	# goalBar sits under the last score card, lined up with it. The finale doubles it.
	var zoom := 1.0 + _bar_zoom
	var at := Vector2(1.12, 0.55 - 0.28 * float(_players)).lerp(Vector2(0.0, -0.6), _bar_zoom)
	var frame := _aspect_rect(at.x, at.y, 0.39 * zoom, 0.126 * zoom)
	_bar.position = frame.position
	_bar.size = frame.size
	_bar.queue_redraw()


## How much of the maze everyone has cleared together.
func _draw_bar() -> void:
	var tall := _bar.size.y * 0.62
	var tube := Rect2(tall * 0.2, (_bar.size.y - tall) * 0.5, _bar.size.x - tall * 0.4, tall)
	_ART.bar(_bar, tube, float(_taken.size()) / float(maxi(_treasures.size(), 1)), 0.0, Color(0.0, 0.7, 0.0))
	_ART.write(_bar, "%d / %d" % [_taken.size(), _treasures.size()], tube.get_center(), int(tall * 0.75), tube.size.x * 0.8, Color.WHITE, _ART.INK, int(tall * 0.24))


func _place_cogs() -> void:
	# Four Flunkies for each toon.
	var hood: int = _RIDE.like_hood()
	var slow: Array = _SLOW.get(hood, _SLOW[2000])
	var fast: Array = _FAST.get(hood, _FAST[2000])
	var periods: Array = slow[_players - 1] + fast[_players - 1]
	shared_shuffle(periods)
	for index in periods.size():
		var tile := _walkable_start(int(_STARTS[index].x * float(_width)), int(_STARTS[index].y * float(_height)))
		var cog := Flunky.new()
		cog.set_physics_process(false)
		add_child(cog)
		var world := _tile_world(tile.x, tile.y)
		cog.position = _panda(world.x, world.y, 0.1)
		cog.face_heading(180.0)
		# Each Cog has its own dice, so it turns the same way on every screen.
		var dice := RandomNumberGenerator.new()
		dice.seed = shared_int(1 << 30)
		_cogs.append({
			"node": cog,
			"dice": dice,
			"here": tile,
			"next": tile,
			"holds": [tile] as Array[Vector2i],
			"dir": 1,
			"last_dir": 1,
			"period": int(periods[index]),
			"leg_tick": 0,
			"think_tick": index * int(_TICKS) / 20,
		})


## Every screen runs the same thoughts in the same order, however fast it draws.
func _walk_cogs(delta: float) -> void:
	if _players > 1:
		_clock = maxf(_clock, ToonNet.now() - float(ToonNet.trolley_row().get("rules_until", 0)) / 1000.0)
	else:
		_clock += delta
	var now := int(_clock * _TICKS)
	var due: Array[Vector2i] = []
	for index in _cogs.size():
		var tick := int(_cogs[index]["think_tick"])
		while tick <= now:
			due.append(Vector2i(tick, index))
			tick += int(_cogs[index]["period"])
	due.sort()
	var tick := 0
	for order in due.size():
		if due[order].x > tick:
			tick = due[order].x
			# The Cogs that think later in this tick have already reached their next cell.
			for later in range(order + 1, due.size()):
				if due[later].x > tick:
					break
				var waiting := _cogs[due[later].y]
				waiting["holds"] = [waiting["next"]] as Array[Vector2i]
		_think(_cogs[due[order].y], tick)
	for cog in _cogs:
		_move_cog(cog, delta)


func _think(cog: Dictionary, tick: int) -> void:
	var here: Vector2i = cog["next"]
	cog["here"] = here
	cog["last_dir"] = cog["dir"]
	cog["dir"] = _choose_dir(cog, here, _other_tiles(cog))
	cog["next"] = _step_tile(int(cog["dir"]), here.x, here.y)
	cog["holds"] = [here, cog["next"]] as Array[Vector2i]
	cog["leg_tick"] = tick
	cog["think_tick"] = tick + int(cog["period"])


func _move_cog(cog: Dictionary, delta: float) -> void:
	var crossing := float(cog["period"]) / _TICKS
	var along := (_clock - float(cog["leg_tick"]) / _TICKS) / crossing
	var here: Vector2i = cog["here"]
	var next: Vector2i = cog["next"]
	var world := _tile_world(here.x, here.y).lerp(_tile_world(next.x, next.y), clampf(along, 0.0, 1.0))
	var node := cog["node"] as Flunky
	node.position = _panda(world.x, world.y, 0.1)
	# Turning takes the first 0.6 of a cell.
	var from := deg_to_rad(_HEADINGS[int(cog["last_dir"])])
	var to := deg_to_rad(_HEADINGS[int(cog["dir"])])
	node.face_heading(rad_to_deg(lerp_angle(from, to, clampf(along / 0.6, 0.0, 1.0))))
	# Walk clip is authored for MazeSuit.DEFAULT_SPEED of 4 units a second.
	node.play_walk(delta * (_cell / crossing) / 4.0)


func _choose_dir(cog: Dictionary, here: Vector2i, blocked: Array[Vector2i]) -> int:
	var dice := cog["dice"] as RandomNumberGenerator
	var direction := int(cog["dir"])
	var opposite := _OPPOSITE[direction]
	# One time in four it walks on, if it can.
	if dice.randi() % 4 == 0 and _open_ahead(direction, here, blocked):
		return direction
	# In the harder playgrounds it can also turn back for no reason.
	if _TURN_AROUND_HOODS.has(_RIDE.like_hood()) and dice.randi() % 30 == 0 and _open_ahead(opposite, here, blocked):
		return opposite
	var options: Array[int] = [0, 1, 2, 3]
	options.erase(opposite)
	while not options.is_empty():
		var pick := options[dice.randi() % options.size()]
		if _open_ahead(pick, here, blocked):
			return pick
		options.erase(pick)
	return opposite


func _open_ahead(direction: int, here: Vector2i, blocked: Array[Vector2i]) -> bool:
	var next := _step_tile(direction, here.x, here.y)
	return _suit_walkable(next.x, next.y, blocked)


func _step_tile(direction: int, tx: int, ty: int) -> Vector2i:
	match direction:
		0:
			return Vector2i(tx, ty + 1)
		1:
			return Vector2i(tx, ty - 1)
		2:
			return Vector2i(tx - 1, ty)
		_:
			return Vector2i(tx + 1, ty)


func _other_tiles(cog: Dictionary) -> Array[Vector2i]:
	var taken: Array[Vector2i] = []
	for other in _cogs:
		if is_same(other, cog):
			continue
		taken.append_array(other["holds"])
	return taken


func _walkable_start(tx: int, ty: int) -> Vector2i:
	var count := 0
	var limit := 0
	var toggle := 0
	var direction := 0
	var guard := 0
	while not _suit_walkable(tx, ty, []) and guard < 400:
		guard += 1
		match direction:
			0:
				tx -= 1
			1:
				ty -= 1
			2:
				tx += 1
			_:
				ty += 1
		count += 1
		if count > limit:
			count = 0
			direction = (direction + 1) % 4
			toggle += 1
			if (toggle & 1) == 0:
				limit += 1
	return Vector2i(tx, ty)


func _suit_walkable(tx: int, ty: int, blocked: Array[Vector2i]) -> bool:
	# MazeBase.isWalkable: the suit stands on a corner, so four cells must be open.
	if tx <= 0 or ty <= 0 or tx >= _width or ty >= _height:
		return false
	if _solid_cell(tx, ty) or _solid_cell(tx - 1, ty) or _solid_cell(tx, ty - 1) or _solid_cell(tx - 1, ty - 1):
		return false
	return not blocked.has(Vector2i(tx, ty))


func _tile_world(tx: int, ty: int) -> Vector2:
	return Vector2((float(tx) - float(_origin_x)) * _cell, (float(ty) - float(_origin_y)) * _cell)


func _solid_cell(tx: int, ty: int) -> bool:
	if _table.is_empty() or tx < 0 or ty < 0 or tx >= _width or ty >= _height:
		return true
	var row: Array = _table[ty]
	return int(row[tx]) == 1
