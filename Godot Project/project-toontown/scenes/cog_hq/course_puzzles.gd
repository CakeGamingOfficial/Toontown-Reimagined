extends Node

## The locks of a Golf Course and what opens them. A tee-off room has mole_field.gd and a
## green has putting_green.gd, both played in the room. Their door opens either way, matching
## the server. A battle blocker is the lock a row of Cogs keeps shut. It never stops a toon,
## and walking into it is the same as walking into its row of Cogs.

const _RUN := preload("res://scenes/cog_hq/course_run.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _HELP := preload("res://scenes/cog_hq/help_buttons.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _DOOR := preload("res://scenes/cog_hq/cog_door.gd")
const _RESTOCK := preload("res://scenes/cog_hq/restock.gd")
const _GAME := preload("res://scenes/cog_hq/course_game.gd")
const _MOLES := preload("res://scenes/cog_hq/mole_field.gd")
const _GREEN := preload("res://scenes/cog_hq/putting_green.gd")
## The lock a row of Cogs keeps shut on a mole field or a green.
const _GUARD := -1

var _doors: Array[Dictionary] = []
var _blockers: Array[Dictionary] = []
## One for each mole field and green: the room it is in, and the game itself.
var _games: Array[Dictionary] = []
var _mazes: Array[Dictionary] = []
var _barrels: Array[Dictionary] = []
var _layer: CanvasLayer
var _clock: TextureRect
var _clock_number: Label
## What a bomb mole, a lost green or a late maze takes off.
var _hazard := 20


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	if host.scene_file_path.get_file() != "bossbot_course.tscn":
		return
	if host.get_node_or_null("CoursePuzzles") != null:
		return
	var script := load("res://scenes/cog_hq/course_puzzles.gd") as GDScript
	var node := script.new() as Node
	node.name = "CoursePuzzles"
	host.add_child(node)


func piece_busy(piece: int) -> bool:
	for item: Dictionary in _games:
		if int(item["piece"]) == piece and not bool(item["done"]):
			return true
	return false


func _ready() -> void:
	var rooms: Dictionary = _RUN.book().get("rooms", {})
	var host := get_parent()
	if host == null:
		return
	var plan := _RUN.floor_plan()
	var trip := _TRIPS.floor_seed("bossbot_course.tscn")
	_hazard = int(plan.get("hazard", _hazard))
	for child in host.get_children():
		if not str(child.name).begins_with("Piece"):
			continue
		var piece := child as Node3D
		if piece == null:
			continue
		var spec: Variant = rooms.get(str(int(piece.get_meta("room", -1))), {})
		if not (spec is Dictionary):
			continue
		var piece_index := int(piece.get_meta("piece", 0))
		var room_id := int(piece.get_meta("room", -1))
		if _NEW.is_new(room_id):
			_barrels.append_array(_RESTOCK.furnish(piece.get_node("Room%d" % room_id), room_id, trip))
		elif piece_index == 0 and _RUN.floor > 0:
			_barrels.append_array(_RESTOCK.tee(piece, trip))
		for item in (spec as Dictionary).get("entities", []):
			if item is Dictionary:
				_add(piece, piece_index, item)
		if bool(plan["pieces"][piece_index].get("guarded", false)):
			_guard(piece_index)
	# Every stop but the first has one of each by its entrance, and one room has one more.
	var stops := float(_RUN.stops())
	_RESTOCK.share(_barrels, "course", _RUN.course, {"healBarrel": stops, "gagBarrel": stops, "beanBarrel": 1.0})
	_help_buttons(host)
	# Everyone on the course gets the same hedges. A course is made from its number.
	seed(hash([_RUN.course, _RUN.layout, _RUN.floor]))
	_prepare_mazes(host)
	randomize()
	_layer = CanvasLayer.new()
	_layer.name = "CourseGames"
	_layer.layer = 28
	add_child(_layer)
	_clock = TextureRect.new()
	_clock.name = "MazeClock"
	_clock.texture = preload("res://assets/gui/purchase/alarm_clock.png")
	_clock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock.visible = false
	_layer.add_child(_clock)
	_clock_number = Label.new()
	_clock_number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock_number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock.add_child(_clock_number)


## A helper button past each new room that has hazards.
func _help_buttons(host: Node) -> void:
	var help := _HELP.new()
	help.name = "HelpButtons"
	help.hazards = self
	add_child(help)
	var pieces: Array[Node3D] = host.get_node("CourseFloor").get("_pieces")
	for index: int in pieces.size() - 1:
		var id := int(pieces[index].get_meta("room", 0))
		if _NEW.is_new(id) and bool(_NEW.facts(id).get("HAZARD", false)):
			help.add(str(id), _NEW.facts(id)["HELP"], pieces[index], pieces[index + 1])


## A helper button: nothing in that room can hurt a Toon again on this floor.
func shut_room(id: String, quiet: bool) -> void:
	for own: Node in get_parent().find_children("Room" + id, "", true, false):
		own.call("shut", quiet)


func _physics_process(delta: float) -> void:
	var toon := _toon()
	if toon == null:
		return
	var here := Vector3.ZERO
	if toon.has_method("battle_point"):
		here = toon.call("battle_point")
	_poll_shared()
	_poll_doors(here)
	_poll_blockers(here)
	_poll_mazes(toon, here, delta)
	_RESTOCK.poll(_barrels, toon, here)
	for item: Dictionary in _games:
		(item["game"] as _GAME).toon = toon


func _add(piece: Node3D, piece_index: int, spec: Dictionary) -> void:
	var kind := str(spec.get("type", ""))
	var ent_id := int(spec.get("id", 0))
	var node := _find(piece, "ent-%d" % ent_id)
	match kind:
		"door":
			if node != null:
				_doors.append(_make_door(node, piece_index, spec))
		"battleBlocker":
			if node != null:
				_blockers.append({"id": ent_id, "piece": piece_index, "cell": int(spec.get("cellId", 0)), "open": false, "node": node, "radius": float(spec.get("radius", 10.0))})
		"moleField", "golfGreenGame":
			if node != null:
				var game: _GAME = null
				if kind == "moleField":
					game = _MOLES.new()
				else:
					game = _GREEN.new()
				_add_game(game, node, piece_index, spec)


func _add_game(game: _GAME, node: Node3D, piece_index: int, spec: Dictionary) -> void:
	game.name = "Game%d" % piece_index
	game.spec = spec
	add_child(game)
	game.setup(node, piece_index, spec, _hazard)
	var item := {"id": int(spec.get("id", 0)), "piece": piece_index, "node": node, "spec": spec, "game": game, "done": false}
	_games.append(item)
	game.beaten.connect(_beaten.bind(item))


func _beaten(won: bool, item: Dictionary) -> void:
	if bool(item["done"]):
		return
	item["done"] = true
	if won and not _TRIPS.marks().has(_game_key(item)):
		_TRIPS.mark(_game_key(item), true)
	_fire(int(item["piece"]), int(item["id"]))


func holds_camera() -> bool:
	return _games.any(func(item: Dictionary) -> bool: return (item["game"] as _GAME).holds_camera())


func aim(camera: Camera3D) -> void:
	for item: Dictionary in _games:
		var game: _GAME = item["game"]
		if game.holds_camera():
			game.aim(camera)
			return


## A challenge one Toon beats is beaten for the group. Anyone still playing it
## shares the win.
func _poll_shared() -> void:
	var marks := _TRIPS.marks()
	if marks.is_empty():
		return
	for item: Dictionary in _games:
		if not bool(item["done"]) and marks.has(_game_key(item)):
			(item["game"] as _GAME).win_shared()


func _game_key(item: Dictionary) -> String:
	return "game:%d:%d" % [int(item["piece"]), int(item["id"])]


func _poll_doors(here: Vector3) -> void:
	for door in _doors:
		if bool(door["opened"]):
			continue
		var the_ready := true
		for lock in door["locks"]:
			if not bool((lock as Dictionary)["open"]):
				the_ready = false
		if not the_ready:
			continue
		var node: Node3D = door["node"]
		if node.global_position.distance_to(here) > 18.0:
			continue
		door["opened"] = true
		_DOOR.open(node, false)


func _poll_blockers(here: Vector3) -> void:
	var cogs := get_parent().get_node_or_null("StreetSuits")
	if cogs == null or not cogs.has_method("cell_clear"):
		return
	for blocker in _blockers:
		if bool(blocker["open"]):
			continue
		if not bool(cogs.call("cell_clear", int(blocker["piece"]), int(blocker["cell"]))):
			var node := blocker.get("node") as Node3D
			var fight := get_parent().get_node_or_null("StreetFight")
			if fight != null and node != null and node.is_visible_in_tree() and node.to_local(here).length() <= float(blocker["radius"]):
				fight.call("touch_cell", int(blocker["cell"]), int(blocker["piece"]))
			continue
		blocker["open"] = true
		_fire(int(blocker["piece"]), int(blocker["id"]))


func _fire(piece: int, ent_id: int) -> void:
	for door in _doors:
		if int(door["piece"]) != piece:
			continue
		for lock in door["locks"]:
			if int((lock as Dictionary)["event"]) == ent_id and not bool((lock as Dictionary)["open"]):
				(lock as Dictionary)["open"] = true
				_DOOR.unlock(door["node"], (door["locks"] as Array).find(lock))


func _prepare_mazes(host: Node) -> void:
	for child in host.get_children():
		if not str(child.name).begins_with("Piece"):
			continue
		var piece := child as Node3D
		if piece == null:
			continue
		var sections: Array[Node3D] = []
		_collect(piece, "Maze_Inside", false, sections)
		if sections.is_empty():
			continue
		sections.sort_custom(func(a: Node3D, b: Node3D) -> bool: return str(a.name) < str(b.name))
		# The whole group walks the same maze, so the dice come from the floor.
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([_RUN.course, _RUN.layout, _RUN.floor, str(piece.name)])
		var roll: Array = [0, 0, 90, 90, 180, 180, 270, 270]
		for index: int in range(roll.size() - 1, 0, -1):
			var other := dice.randi_range(0, index)
			var held: int = roll[index]
			roll[index] = roll[other]
			roll[other] = held
		for index in sections.size():
			sections[index].rotate_object_local(Vector3(0.0, 0.0, 1.0), deg_to_rad(float(roll[index % roll.size()])))
		var names: Array = []
		if sections.size() == 2:
			names = ["HedgeBlock_0_1"]
		elif sections.size() == 4:
			var choices: Array = [
				["HedgeBlock_0_1", "HedgeBlock_1_3", "HedgeBlock_2_3"],
				["HedgeBlock_0_2", "HedgeBlock_2_3", "HedgeBlock_1_3"],
				["HedgeBlock_0_1", "HedgeBlock_0_2", "HedgeBlock_1_3", "HedgeBlock_2_3"],
			]
			names = choices[dice.randi_range(0, choices.size() - 1)]
		for block_name in names:
			var blocks: Array[Node3D] = []
			_collect(piece, str(block_name), true, blocks)
			for block in blocks:
				block.queue_free()
		var entrance := _find(piece, "ENTRANCE")
		var finish := _find(piece, "finish")
		if entrance == null or finish == null:
			continue
		_mazes.append({
			"entrance": entrance,
			"finish": finish,
			"duration": 35.0 + 15.0 * float(sections.size()),
			"left": 0.0,
			"started": false,
			"done": false,
		})


func _poll_mazes(toon: Node, here: Vector3, delta: float) -> void:
	# The race waits while a Cog has this Toon in a battle, and its clock leaves the screen.
	var fight := get_parent().get_node_or_null("StreetFight")
	if fight != null and bool(fight.call("in_my_fight")):
		if _clock != null:
			_clock.visible = false
		return
	var showing := false
	var left := 0.0
	for maze in _mazes:
		if bool(maze.get("done", false)):
			continue
		var entrance: Node3D = maze.get("entrance")
		var finish: Node3D = maze.get("finish")
		if entrance == null or finish == null:
			continue
		if not bool(maze.get("started", false)):
			if entrance.global_position.distance_to(here) > 8.0:
				continue
			maze["started"] = true
			maze["left"] = float(maze["duration"])
			if toon.has_method("show_notice"):
				toon.call("show_notice", "Race through the Hedge Maze for a laff bonus!")
		maze["left"] = float(maze["left"]) - delta
		showing = true
		left = float(maze["left"])
		if finish.global_position.distance_to(here) <= 15.0:
			maze["done"] = true
			showing = false
			if toon.has_method("heal"):
				toon.call("heal", 200)
			if toon.has_method("show_notice"):
				toon.call("show_notice", "You finished the Hedge Maze in 1st place!")
			continue
		if float(maze["left"]) <= 0.0:
			maze["done"] = true
			showing = false
			if toon.has_method("squish"):
				toon.call("squish", _hazard)
			if toon.has_method("plant"):
				toon.call("plant", finish.global_position, 0.0)
			if toon.has_method("show_notice"):
				toon.call("show_notice", "Time is up in the Hedge Maze!")
	if _clock == null:
		return
	_clock.visible = showing
	if showing:
		_wind_clock(maxi(ceili(left), 0))


## The race's alarm clock, beside the friends button. Its last ten seconds are red and it shakes.
func _wind_clock(seconds: int) -> void:
	var view := get_viewport().get_visible_rect().size
	var tall := view.y * preload("res://scenes/shticker/ui_settings.gd").size_up()
	var side := tall * 0.16
	var hurry := seconds <= 10
	_clock.size = Vector2(side, side)
	_clock.position = Vector2(view.x - tall * 0.185 - side, tall * 0.012)
	_clock.pivot_offset = _clock.size * 0.5
	_clock.rotation = sin(Time.get_ticks_msec() * 0.03) * 0.06 if hurry else 0.0
	ToonGui.style_label(_clock_number, Color(0.85, 0.05, 0.05) if hurry else Color(0.1, 0.12, 0.3), int(side * (0.3 if seconds > 99 else 0.38)), Color.TRANSPARENT, 0)
	_clock_number.text = str(seconds)
	ToonGui.clock_number(_clock_number, Rect2(Vector2.ZERO, _clock.size))


func _collect(node: Node, piece: String, exact: bool, found: Array[Node3D]) -> void:
	var node_name := str(node.name)
	var hit := node_name == piece if exact else node_name.begins_with(piece)
	if hit and node is Node3D:
		found.append(node as Node3D)
	for child in node.get_children():
		_collect(child, piece, exact, found)


func _make_door(node: Node3D, piece_index: int, spec: Dictionary) -> Dictionary:
	var locks: Array[Dictionary] = []
	var shut: Array[int] = []
	for index: int in 4:
		var event_id := int(spec.get("unlock%dEvent" % index, 0))
		var opened := int(spec.get("isLock%dUnlocked" % index, 0)) == 1 or event_id == 0
		locks.append({"event": event_id, "open": opened})
		if not opened:
			shut.append(index)
	if bool(_RUN.floor_plan()["pieces"][piece_index].get("guarded", false)):
		shut.append(0)
	_DOOR.dress(node, shut)
	return {"piece": piece_index, "node": node, "locks": locks, "opened": false}


## A row of Cogs in front of a door is one more lock on it.
func _guard(piece_index: int) -> void:
	for door: Dictionary in _doors:
		if int(door["piece"]) == piece_index:
			door["locks"][0] = {"event": _GUARD, "open": false}
	_blockers.append({"id": _GUARD, "piece": piece_index, "cell": 0, "open": false})


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


func _find(node: Node, node_name: String) -> Node3D:
	if node is Node3D and str(node.name) == node_name:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, node_name)
		if found != null:
			return found
	return null
