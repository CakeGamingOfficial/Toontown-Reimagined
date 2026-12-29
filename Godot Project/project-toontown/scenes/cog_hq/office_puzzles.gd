extends Node

## Lasers, doors, buttons, stompers, cameras, platforms, goons, and barrels
## from the Lawbot office room specs. The lights room's jellybean barrel is the
## one spec barrel that shipped without a tank. A laser's switch button wins it outright.
## Mine Sweeper and Avoid have no win in the leaked source; clearing the safe
## tiles, or lasting three Avoid cycles, finishes those two so the room can
## be completed when its button is out of reach.

const _LOOK := preload("res://scenes/cog_hq/goon_look.gd")
const _RUN := preload("res://scenes/cog_hq/office_run.gd")
const _TRIPS := preload("res://scenes/cog_hq/facility_trips.gd")
const _COGS := preload("res://scenes/cog_hq/office_cogs.gd")
const _PRESS := "res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg"
const _DOOR := preload("res://scenes/cog_hq/cog_door.gd")
const _LASER_ON := "res://assets/cog_hq/audio/LB_laser_beam_on_2.ogg"
const _LASER_OFF := "res://assets/cog_hq/audio/LB_laser_beam_off_2.ogg"
const _SHUTTER := "res://assets/cog_hq/audio/LB_camera_shutter_2.ogg"
const _LABEL := preload("res://scenes/cog_hq/barrel_label.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _TOON_WIDE := 0.8
const _MAKER := preload("res://scenes/cog_hq/office_maker.gd")
const _VERSIONS := preload("res://scenes/cog_hq/office_versions.gd")
const _NEW := preload("res://scenes/cog_hq/new_rooms.gd")
const _HELP := preload("res://scenes/cog_hq/help_buttons.gd")
const _SLUMP := preload("res://assets/cog_hq/audio/CHQ_GOON_hunker_down.ogg")

## What the group reads when a room's helper button is pressed.
const _HELPED: Dictionary[int, String] = {
	3: "%s shut off the stompers and cameras!",
	5: "%s shut off the Goons!",
	6: "%s shut off the stompers!",
	7: "%s shut off the cameras!",
	9: "%s shut off the Goon!",
	11: "%s shut off the stompers and the camera!",
	12: "%s shut off the cameras!",
	100: "%s shut off the Goons!",
	101: "%s shut off the stompers and cameras!",
	102: "%s shut off the Goons!",
	103: "%s shut off the stompers, cameras and moving walls!",
}
## The last camera of this room shines on one side of the doorway, so its button is on
## the other.
const _HELP_CLEAR: Dictionary[int, Vector3] = {7: Vector3(-2.4, 0.0, 2.6)}
## A room with a row of Cogs at the way out has its button in front of them, far enough
## off that stepping on it does not start the battle.
const _HELP_SPOTS: Dictionary[int, Vector3] = {
	3: Vector3(0.0, 0.0, -27.0),
	5: Vector3(-14.0, 0.0, -14.5),
	11: Vector3(-14.0, 0.0, -14.5),
	12: Vector3(0.0, 0.0, -28.0),
	100: Vector3(0.0, 0.0, -27.0),
	102: Vector3(0.0, 0.0, -30.0),
}
## The bookcases that leave the way open at the far end of their move. The others leave
## it open where they start.
const _OPEN_FAR: Array[int] = [10031, 10034]
const _SYMBOLS := preload("res://assets/cog_hq/new_rooms/laser_symbols.png")
## Where each symbol is in that picture. One to eight come first.
const _PICTURES: Dictionary[int, int] = {12: 8, 10: 9, 11: 9, 13: 10, 14: 11, 16: 12, 17: 13, 15: 14}
const _LIGHT_RED := Color(1.0, 0.16, 0.12)
## How fast a camera's light goes from mark to mark.
const _LIGHT_SPEED := 4.0
## A Toon this far above a light's floor is out of it.
const _LIGHT_TALL := 8.0
## Movers that turn what they move instead of sliding it, in degrees.
const _TURNS: Dictionary[int, float] = {100011: 360.0}
## How much faster a Goon goes while it makes up for being stunned.
const _GOON_RUSH := 1.6
const _STAND := 0.8
const _CONE_SIDES := 24
const _CLEAR := 0.05

var _lasers: Array[Dictionary] = []
var _buttons: Array[Dictionary] = []
var _doors: Array[Dictionary] = []
var _stompers: Array[Dictionary] = []
var _cameras: Array[Dictionary] = []
var _platforms: Array[Dictionary] = []
var _movers: Array[Dictionary] = []
var _goons: Array[Dictionary] = []
var _look := _LOOK.new()
var _barrels: Array[Dictionary] = []
var _blockers: Array[Dictionary] = []
var _told := false
## What every hazard takes off on a made floor. Nought leaves the original numbers.
var _hazard := 0
## This room has a door that waits for its rows, so nothing has to stop a toon mid-room.
var _made_room := false
var _locks: Node
## The new rounds of the Goons in the room being set up, if this is its second version.
var _rounds: Dictionary = {}
## The server's clock, so everyone in the group sees every hazard at the same place.
var _time := 0.0


static func place(host: Node) -> void:
	if Engine.is_editor_hint() or host == null:
		return
	if host.scene_file_path.get_file() != "lawbot_office.tscn":
		return
	if host.get_node_or_null("OfficePuzzles") != null:
		return
	var script := load("res://scenes/cog_hq/office_puzzles.gd") as GDScript
	var node := script.new() as Node
	node.name = "OfficePuzzles"
	host.add_child(node)


func _ready() -> void:
	_time = fposmod(ToonNet.now(), 3600.0)
	# Everyone on the floor gets the same laser fields.
	seed(_TRIPS.floor_seed("lawbot_office.tscn"))
	var rooms: Dictionary = _RUN.book().get("rooms", {})
	var the_floor := _RUN.floor_plan()
	_hazard = int(the_floor.get("hazard", 0))
	var locked: Dictionary = {}
	for lock: Dictionary in the_floor.get("locks", []):
		locked[int(lock["piece"])] = true
	var host := get_parent()
	if host == null:
		return
	for child in host.get_children():
		if not str(child.name).begins_with("Piece"):
			continue
		var piece := child as Node3D
		if piece == null:
			continue
		var room_id := int(piece.get_meta("room", 0))
		var spec: Variant = rooms.get(str(room_id), {})
		if not (spec is Dictionary):
			continue
		var piece_index := int(piece.get_meta("piece", 0))
		_made_room = locked.has(piece_index)
		var row: Dictionary = the_floor["pieces"][piece_index]
		var changed := _VERSIONS.changes(row)
		_rounds = _VERSIONS.rounds(row)
		for pair: Array in _VERSIONS.swaps(row):
			_swap(_find(piece, "ent-%d" % int(pair[0])), _find(piece, "ent-%d" % int(pair[1])))
		for item in (spec as Dictionary).get("entities", []):
			if item is Dictionary:
				_add(piece, piece_index, (item as Dictionary).merged(changed.get(int((item as Dictionary).get("id", 0)), {}), true))
		if _NEW.is_new(room_id):
			var own := piece.get_node("Room%d" % room_id)
			if own.has_method("entities"):
				for item: Dictionary in own.call("entities", int(own.get("version"))):
					_add(piece, piece_index, item)
		_lights_barrel(piece, room_id)
	randomize()
	_take_cages(host)
	_help_buttons(host)


func _physics_process(delta: float) -> void:
	var toon := _toon()
	var body := _feet()
	if toon == null or body == null:
		return
	# A slow moment while loading puts this clock behind. It catches up with the
	# server's, and never runs backward.
	var behind := wrapf(fposmod(ToonNet.now(), 3600.0) - fposmod(_time, 3600.0), -1800.0, 1800.0)
	_time += maxf(delta + behind * (1.0 if behind > 0.5 else 0.1), 0.0)
	_poll_platforms(body)
	var here := body.global_position
	_poll_shared()
	_poll_buttons(here)
	_poll_lasers(toon, here, delta)
	_poll_doors(here)
	_poll_stompers(toon, body, delta)
	_poll_movers(delta)
	_poll_cameras(toon, here, delta)
	_poll_goons(toon, here, delta)
	_poll_barrels(toon, here)
	_poll_blockers(here)


## Trades the places of two barrels.
func _swap(one: Node3D, other: Node3D) -> void:
	if one == null or other == null:
		return
	var the_place := one.global_transform
	one.global_transform = other.global_transform
	other.global_transform = the_place


## One helper button for each room with hazards. Only the made floors have them.
func _help_buttons(host: Node) -> void:
	var the_floor := host.get_node_or_null("OfficeFloor")
	if the_floor == null or _RUN.layout < _MAKER.FIRST_MADE:
		return
	var rows: Array[int] = []
	for lock: Dictionary in _RUN.floor_plan().get("locks", []):
		rows.append(int(lock["piece"]))
	var help := _HELP.new()
	help.name = "HelpButtons"
	help.hazards = self
	add_child(help)
	var pieces: Array[Node3D] = the_floor.get("_pieces")
	for index: int in pieces.size() - 1:
		var id := int(pieces[index].get_meta("room", 0))
		if _NEW.is_new(id) and bool(_NEW.facts(id).get("HAZARD", false)):
			help.add(str(id), _NEW.facts(id)["HELP"], pieces[index], pieces[index + 1])
			continue
		if not _HELPED.has(id) or not pieces[index + 1].has_node("DoorFrame"):
			continue
		var spot: Vector3 = _HELP_SPOTS.get(id, _HELP.SPOT) if rows.has(index) else _HELP_CLEAR.get(id, _HELP.SPOT)
		help.add(str(id), _HELPED[id], pieces[index], pieces[index + 1], spot)


## A helper button: nothing in that room can hurt a Toon again on this floor. Quiet is
## for a Toon who comes in after it was pressed. The lifts and moving platforms never
## hurt anyone and carry Toons to barrels, so they keep going.
func shut_room(id: String, quiet: bool) -> void:
	if _NEW.is_new(int(id)):
		for own in get_parent().find_children("Room" + id, "", true, false):
			own.call("shut", quiet)
		return
	for list: Array[Dictionary] in [_stompers, _cameras, _goons, _movers]:
		for item: Dictionary in list:
			if int(item["room"]) != int(id) or item.has("off"):
				continue
			item["off"] = true
			item["quiet"] = quiet
	for goon: Dictionary in _goons:
		if int(goon["room"]) == int(id):
			_slump(goon)


func _slump(goon: Dictionary) -> void:
	var quiet := bool(goon["quiet"])
	goon["fallen"] = 60.0 if quiet else 0.0
	var node := goon["node"] as Node3D
	if quiet or node == null:
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _SLUMP
	voice.max_distance = 60.0
	voice.unit_size = 8.0
	node.add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


## The barrels that a row of Cogs is guarding.
func _take_cages(host: Node) -> void:
	_locks = host.get_node_or_null("OfficeFloor/OfficeLocks")
	if _locks == null:
		return
	for row: Dictionary in _locks.get("barrels"):
		var track := _LABEL.track_for(int(row["id"]), row["track"])
		_LABEL.dress(row["root"], String(row["kind"]), track, int(row["level"]))
		_barrels.append({
			"node": row["root"], "kind": row["kind"], "used": false, "track": track, "cell": row["cell"],
			"spec": {"rewardPerGrab": row["grab"], "gagLevel": row["level"]},
		})


func _harm(original: int) -> int:
	return _hazard if _hazard > 0 else original


func _add(piece: Node3D, piece_index: int, spec: Dictionary) -> void:
	var kind := str(spec.get("type", ""))
	var ent_id := int(spec.get("id", 0))
	var node := _find(piece, "ent-%d" % ent_id)
	if node == null and kind != "collisionSolid":
		return
	match kind:
		"laserField":
			_lasers.append(_make_laser(node, piece_index, spec))
		"button":
			_buttons.append({"id": ent_id, "piece": piece_index, "node": node, "on": false, "left": -1.0, "seconds": float(spec.get("secondsOn", -1.0))})
		"door":
			_doors.append(_make_door(node, piece_index, spec))
		"stomper":
			_stompers.append(_make_stomper(node, spec))
			_stompers[-1]["room"] = int(piece.get_meta("room", 0))
		"securityCamera":
			_cameras.append({"node": node, "radius": float(spec.get("radius", 15.0)), "damage": _harm(int(spec.get("damPow", 8))), "left": 0.0, "beam": _beam(node), "light": _floor_light(node, float(spec.get("radius", 15.0)))})
			_cameras[-1]["room"] = int(piece.get_meta("room", 0))
			_cameras[-1]["marks"] = _marks(piece, spec)
			_cameras[-1]["legs"] = _legs(_cameras[-1]["marks"])
			_cameras[-1]["start"] = float(spec.get("lightStart", 0.0))
			var lens: Array = spec.get("projector", [0.0, 0.0, 25.0])
			_cameras[-1]["lens"] = Vector3(float(lens[0]), float(lens[1]), float(lens[2]))
		"platform":
			_platforms.append(_make_platform(node, spec))
		"mover":
			_movers.append(_make_mover(piece, spec))
			_movers[-1]["room"] = int(piece.get_meta("room", 0))
			_movers[-1]["turn"] = float(_TURNS.get(ent_id, 0.0))
			_movers[-1]["far"] = _OPEN_FAR.has(int(spec.get("entity2Move", 0)))
		"goon":
			_goons.append(_make_goon(piece, node, spec))
			_goons[-1]["room"] = int(piece.get_meta("room", 0))
		"gagBarrel", "healBarrel":
			var track := _LABEL.track_for(ent_id, spec.get("gagTrack", "random"))
			if node != null:
				_LABEL.dress(node, kind, track, int(spec.get("gagLevel", 0)))
			_barrels.append({"node": node, "kind": kind, "spec": spec, "used": false, "track": track})
		"battleBlocker":
			if not _made_room:
				_blockers.append({"node": node, "piece": piece_index, "cell": int(spec.get("cellId", 0)), "radius": float(spec.get("radius", 10.0)), "open": false})
		"collisionSolid":
			if node != null:
				_solid(node, spec)
		"elevatorMarker":
			pass


func _make_laser(node: Node3D, piece_index: int, spec: Dictionary) -> Dictionary:
	var names := ["MineSweeper", "Roll", "Avoid", "Drag"]
	var game := str(spec.get("gridGame", "Roll"))
	if game == "Random":
		game = names[randi() % names.size()]
	var laser := {
		"id": int(spec.get("id", 0)),
		"piece": piece_index,
		"node": node,
		"cell": int(spec.get("cellId", 0)),
		"switch": int(spec.get("switchId", 0)),
		"game": game,
		"sx": float(spec.get("gridScaleX", 20.0)),
		"sy": float(spec.get("gridScaleY", 20.0)),
		"state": "live",
		"retry": int(spec.get("retry", 0)),
		"told": false,
		"tx": -1,
		"ty": -1,
		"age": 0.0,
		"cycles": 0,
		"entered": false,
		"mesh": MeshInstance3D.new(),
	}
	var mesh: MeshInstance3D = laser["mesh"]
	mesh.name = "LaserGrid"
	mesh.set_meta("not_solid", true)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mesh)
	_start_grid(laser)
	_draw_grid(laser)
	return laser


func _start_grid(laser: Dictionary) -> void:
	var game := str(laser["game"])
	var cols := 5
	var rows := 5
	if game == "MineSweeper":
		cols = 7
		rows = 7
	elif game == "Drag":
		cols = 6
		rows = 6
	elif game == "Avoid":
		cols = 8
		rows = 8
	laser["cols"] = cols
	laser["rows"] = rows
	var grid: Array = []
	var hidden: Array = []
	for _x in cols:
		var column: Array = []
		var secret: Array = []
		for _y in rows:
			column.append(0)
			secret.append(0)
		grid.append(column)
		hidden.append(secret)
	laser["grid"] = grid
	laser["hidden"] = hidden
	if game == "Roll":
		for x in cols:
			for y in rows:
				grid[x][y] = 10 if randi() % 2 == 0 else 13
			grid[x][rows - 1] = 12
	elif game == "Drag":
		for x in cols:
			grid[x][rows - 1] = 12
		for symbol in [16, 13, 17]:
			var placed := 0
			var guard := 0
			while placed < 4 and guard < 400:
				guard += 1
				var x := randi() % cols
				var y := 1 + randi() % (rows - 1)
				if int(grid[x][y]) == 0:
					grid[x][y] = symbol
					placed += 1
			_clear_drag(grid, cols, rows, symbol)
	elif game == "Avoid":
		for x in cols:
			for y in rows:
				grid[x][y] = [0, 14, 12][randi() % 3]
	elif game == "MineSweeper":
		var bombs := int(cols * rows / 8) + 1
		var placed := 0
		var guard := 0
		while placed < bombs and guard < 800:
			guard += 1
			var x := randi() % cols
			var y := 1 + randi() % (rows - 1)
			if int(hidden[x][y]) == 12:
				continue
			hidden[x][y] = 12
			placed += 1
		for x in cols:
			for y in rows:
				grid[x][y] = 11 if int(hidden[x][y]) == 12 else 10


func _poll_buttons(here: Vector3) -> void:
	for button in _buttons:
		var node: Node3D = button["node"]
		var local := node.global_transform.affine_inverse() * here
		var standing := Vector2(local.x, local.y).length() < 1.6 and absf(local.z) < 4.0
		var seconds := float(button["seconds"])
		if standing and not bool(button["on"]):
			button["on"] = true
			button["left"] = seconds
			_press(node, true)
			_once(_PRESS)
			_laser_switch(int(button["piece"]), int(button["id"]))
		elif not standing and bool(button["on"]) and seconds < 0.0:
			button["on"] = false
			_press(node, false)


func _laser_switch(piece: int, button_id: int) -> void:
	for laser in _lasers:
		if int(laser["piece"]) == piece and int(laser["switch"]) == button_id and str(laser["state"]) == "live":
			_laser_win(laser)


func _poll_lasers(toon: Node, here: Vector3, delta: float) -> void:
	for laser in _lasers:
		if str(laser["state"]) == "failed":
			var cogs := get_parent().get_node_or_null("StreetSuits")
			if cogs != null and cogs.has_method("cell_clear") and bool(cogs.call("cell_clear", int(laser["piece"]), int(laser["cell"]))):
				laser["state"] = "won"
				_fire(int(laser["piece"]), int(laser["id"]))
			continue
		if str(laser["state"]) != "live":
			continue
		if str(laser["game"]) == "Avoid":
			laser["age"] = float(laser["age"]) + delta
			if float(laser["age"]) >= 2.5:
				laser["age"] = 0.0
				_cycle_avoid(laser)
				if bool(laser["entered"]):
					laser["cycles"] = int(laser["cycles"]) + 1
					if int(laser["cycles"]) >= 3:
						_laser_win(laser)
						continue
		var node: Node3D = laser["node"]
		var local := node.global_transform.affine_inverse() * here
		var sx := float(laser["sx"])
		var sy := float(laser["sy"])
		if local.x <= 0.0 or local.y <= 0.0 or local.x >= sx or local.y >= sy or absf(local.z) > 6.0:
			laser["tx"] = -1
			laser["ty"] = -1
			continue
		# A room with every game in it tells the name of each one.
		if not (bool(laser["told"]) if int(laser["retry"]) > 0 else _told):
			_told = true
			laser["told"] = true
			toon.call("show_notice", _game_name(str(laser["game"])))
		var cols := int(laser["cols"])
		var rows := int(laser["rows"])
		var tile_x := clampi(int(local.x / (sx / float(cols))), 0, cols - 1)
		var tile_y := clampi(int(local.y / (sy / float(rows))), 0, rows - 1)
		if tile_x == int(laser["tx"]) and tile_y == int(laser["ty"]):
			continue
		var old_x := int(laser["tx"])
		var old_y := int(laser["ty"])
		laser["tx"] = tile_x
		laser["ty"] = tile_y
		laser["entered"] = true
		_step_laser(laser, tile_x, tile_y, old_x, old_y)


func _step_laser(laser: Dictionary, tile_x: int, tile_y: int, old_x: int, old_y: int) -> void:
	var grid: Array = laser["grid"]
	var symbol := int(grid[tile_x][tile_y])
	if symbol == 11 or symbol == 12:
		_laser_fail(laser)
		return
	var game := str(laser["game"])
	if game == "Roll":
		if symbol == 10:
			grid[tile_x][tile_y] = 13
		elif symbol == 13:
			grid[tile_x][tile_y] = 10
		if _roll_won(grid, int(laser["cols"]), int(laser["rows"])):
			_laser_win(laser)
			return
	elif game == "Drag":
		if old_x >= 0 and old_y >= 0 and symbol == 0:
			var carried := int(grid[old_x][old_y])
			if carried == 16 or carried == 13 or carried == 17:
				grid[tile_x][tile_y] = carried
				grid[old_x][old_y] = 0
		for carried in [16, 13, 17]:
			if _drag_row(grid, int(laser["cols"]), int(laser["rows"]), carried):
				_clear_symbol(grid, int(laser["cols"]), int(laser["rows"]), carried)
		if _drag_won(grid, int(laser["cols"]), int(laser["rows"])):
			_laser_win(laser)
			return
	elif game == "MineSweeper":
		var hidden: Array = laser["hidden"]
		if int(hidden[tile_x][tile_y]) == 12:
			grid[tile_x][tile_y] = 12
			_draw_grid(laser)
			_laser_fail(laser)
			return
		_reveal(grid, hidden, int(laser["cols"]), int(laser["rows"]), tile_x, tile_y)
		if _mines_won(grid, int(laser["cols"]), int(laser["rows"])):
			_laser_win(laser)
			return
	_draw_grid(laser)


## What the rest of the group has done to the laser fields.
func _poll_shared() -> void:
	var marks := _TRIPS.marks()
	for laser in _lasers:
		if str(laser["state"]) != "live":
			continue
		match str(marks.get(_laser_key(laser), "")):
			"won":
				_laser_win(laser, true)
			"failed":
				_laser_fail(laser, true)


func _laser_key(laser: Dictionary) -> String:
	return "laser:%d:%d" % [int(laser["piece"]), int(laser["id"])]


func _laser_win(laser: Dictionary, told := false) -> void:
	if str(laser["state"]) != "live":
		return
	laser["state"] = "won"
	var mesh: MeshInstance3D = laser["mesh"]
	mesh.visible = false
	_once(_LASER_OFF)
	var toon := _toon_script()
	if toon != null and toon.has_method("heal"):
		toon.call("heal", _RUN.reward)
	_RUN.reward = mini(_RUN.reward + 5, 10)
	if not told:
		_TRIPS.mark(_laser_key(laser), "won")
		_TRIPS.send("cell", {"piece": int(laser["piece"]), "cell": int(laser["cell"]), "reveal": false})
	_fire(int(laser["piece"]), int(laser["id"]))


func _laser_fail(laser: Dictionary, told := false) -> void:
	if str(laser["state"]) != "live":
		return
	if int(laser["retry"]) > 0:
		_try_again(laser)
		return
	laser["state"] = "failed"
	var mesh: MeshInstance3D = laser["mesh"]
	mesh.visible = false
	_once(_LASER_ON)
	_RUN.reward = 5
	if not told:
		_TRIPS.mark(_laser_key(laser), "failed")
		_TRIPS.send("cell", {"piece": int(laser["piece"]), "cell": int(laser["cell"]), "reveal": true})


## This field has no Cogs in it. The Toon goes back to the start of a fresh one.
func _try_again(laser: Dictionary) -> void:
	_once(_LASER_ON)
	_start_grid(laser)
	_draw_grid(laser)
	laser["tx"] = -1
	laser["ty"] = -1
	laser["age"] = 0.0
	laser["cycles"] = 0
	laser["entered"] = false
	(laser["node"] as Node3D).get_parent().call("tripped", int(laser["id"]))


func _fire(piece: int, ent_id: int) -> void:
	for door in _doors:
		if int(door["piece"]) != piece:
			continue
		var locks: Array = door["locks"]
		for index in locks.size():
			var lock: Dictionary = locks[index]
			if int(lock["event"]) == ent_id:
				lock["open"] = true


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
		if node.global_position.distance_to(here) > 12.0:
			continue
		door["opened"] = true
		_DOOR.open(node, false)


func _poll_stompers(toon: Node, body: Node3D, delta: float) -> void:
	for stomper in _stompers:
		var here := body.global_position
		var model: Node3D = stomper["model"]
		if model == null:
			continue
		if stomper.has("off"):
			_raise_stomper(stomper, here, delta)
			continue
		var period := maxf(float(stomper["period"]), 0.2)
		var t := fposmod(_time / period + float(stomper["phase"]), 1.0)
		var span := float(stomper["range"])
		var motion := int(stomper["motion"])
		var along := 0.0
		if motion == 1:
			along = (0.5 + cos(PI + t * TAU) * 0.5) * -span
		elif motion == 3:
			if t < 0.2:
				along = 0.0
			elif t < 0.95:
				along = -span * (t - 0.2) / 0.75
			else:
				along = -span + span * (t - 0.95) / 0.05
		elif motion == 4:
			if t < 0.2:
				along = 0.0
			elif t < 0.65:
				along = -span * (t - 0.2) / 0.45
			elif t < 0.85:
				along = -span
			else:
				along = -span * (1.0 - (t - 0.85) / 0.15)
		else:
			if t < 0.5:
				along = -span * (t / 0.5)
			elif t < 0.75:
				along = -span
			else:
				along = -span * (1.0 - (t - 0.75) / 0.25)
		var before := model.global_position
		var stood := _stands_on(stomper, here)
		model.position.y = float(stomper["rest"]) + along
		# A Toon on a rising head goes up with it and can still walk. A falling one
		# drops out from under them.
		if stood and model.global_position.y > before.y:
			_carry(stomper, body, before)
			here = body.global_position
		var landed := t < float(stomper["last"])
		stomper["last"] = t
		var under := _under_stomper(stomper, here)
		_stomper_solid(stomper, not under)
		if landed and under and toon.has_method("squish"):
			toon.call("squish", int(stomper["damage"]))


## Up to the top of its move, where it stays.
func _raise_stomper(stomper: Dictionary, here: Vector3, delta: float) -> void:
	var model: Node3D = stomper["model"]
	var rest := float(stomper["rest"])
	var other := rest - float(stomper["range"])
	var up := (model.get_parent() as Node3D).global_basis.y.y
	var top := maxf(rest, other) if up > 0.0 else minf(rest, other)
	model.position.y = top if bool(stomper["quiet"]) else move_toward(model.position.y, top, 20.0 * delta)
	_stomper_solid(stomper, not _under_stomper(stomper, here))


## True from the moment a Toon steps under a raised head until they step out.
func _under_stomper(stomper: Dictionary, here: Vector3) -> bool:
	var model: Node3D = stomper["model"]
	var head: AABB = stomper["head"]
	var spot := model.global_transform.affine_inverse() * here
	var close := (
		spot.x > head.position.x - _TOON_WIDE and spot.x < head.end.x + _TOON_WIDE
		and spot.z > head.position.z - _TOON_WIDE and spot.z < head.end.z + _TOON_WIDE
	)
	# The model is stored upside down, so heights are read in the world.
	var bottom := model.global_position.y
	if not close or here.y > bottom + head.size.y - 0.5:
		stomper["under"] = false
	elif here.y < bottom - 0.5:
		stomper["under"] = true
	return bool(stomper["under"])


## A solid head pushes a Toon through the crates below, so it lets go of them.
func _stomper_solid(stomper: Dictionary, solid: bool) -> void:
	if bool(stomper["solid"]) == solid:
		return
	stomper["solid"] = solid
	for body in (stomper["model"] as Node3D).find_children("*", "StaticBody3D", true, false):
		(body as StaticBody3D).collision_layer = 1 if solid else 0


func _poll_cameras(toon: Node, here: Vector3, delta: float) -> void:
	for camera in _cameras:
		var node: Node3D = camera["node"]
		var beam: MeshInstance3D = camera["beam"]
		if camera.has("off"):
			beam.visible = false
			_dim(camera, delta)
			continue
		camera["left"] = float(camera["left"]) - delta
		var radius := float(camera["radius"])
		var spot := _light_spot(camera)
		(camera["light"] as Node3D).global_position = spot
		var lens := node.global_transform * (camera["lens"] as Vector3)
		beam.visible = true
		beam.global_transform = Transform3D(Basis(Vector3(radius, 0.0, 0.0), lens - spot, Vector3(0.0, 0.0, radius)), spot)
		var alarmed := float(camera["left"]) > 0.0
		(beam.material_override as StandardMaterial3D).albedo_color.a = 1.0 if alarmed else 0.45
		var offset := here - spot
		if Vector2(offset.x, offset.z).length() > radius or offset.y < -2.0 or offset.y > _LIGHT_TALL:
			continue
		if alarmed or not node.is_visible_in_tree():
			continue
		camera["left"] = 2.0
		_once(_SHUTTER)
		if toon.has_method("squish"):
			toon.call("squish", int(camera["damage"]))


## The marks a camera's light goes between. The original named up to three.
func _marks(piece: Node3D, spec: Dictionary) -> Array[Node3D]:
	var marks: Array[Node3D] = []
	for index: int in range(1, 4):
		var mark := _find(piece, "ent-%d" % int(spec.get("trackTarget%d" % index, 0)))
		if mark != null:
			marks.append(mark)
	if bool(spec.get("lightBack", false)):
		marks.reverse()
	return marks


## Where a camera's light is now. It goes from mark to mark and round again, always on
## the camera's own floor.
func _light_spot(camera: Dictionary) -> Vector3:
	var marks: Array[Node3D] = camera["marks"]
	var home := (camera["node"] as Node3D).global_position + Vector3.UP * 0.12
	if marks.is_empty():
		return home
	var legs: PackedFloat32Array = camera["legs"]
	var total := 0.0
	for leg: float in legs:
		total += leg
	var gone := fposmod(_time + float(camera["start"]) * total, total)
	for index: int in marks.size():
		if gone < legs[index]:
			var spot := marks[index].global_position.lerp(marks[(index + 1) % marks.size()].global_position, gone / legs[index])
			return Vector3(spot.x, home.y, spot.z)
		gone -= legs[index]
	return Vector3(marks[0].global_position.x, home.y, marks[0].global_position.z)


## How long a light takes from each of its marks to the next. Some marks move, so this
## is worked out once, before they do.
func _legs(marks: Array[Node3D]) -> PackedFloat32Array:
	var legs := PackedFloat32Array()
	for index: int in marks.size():
		legs.append(maxf(marks[index].global_position.distance_to(marks[(index + 1) % marks.size()].global_position) / _LIGHT_SPEED, 0.1))
	return legs


## A light that was shut off fades out.
func _dim(camera: Dictionary, delta: float) -> void:
	var light: MeshInstance3D = camera["light"]
	if not light.visible:
		return
	var paint := light.material_override as StandardMaterial3D
	paint.albedo_color.a = 0.0 if bool(camera["quiet"]) else move_toward(paint.albedo_color.a, 0.0, delta * 1.5)
	light.visible = paint.albedo_color.a > 0.0


func _poll_platforms(body: Node3D) -> void:
	for platform in _platforms:
		var model: Node3D = platform["model"]
		if model == null:
			continue
		var period := maxf(float(platform["period"]), 0.2)
		var wait := clampf(float(platform["wait"]), 0.0, 0.9)
		var t := fposmod(_time / period + float(platform["phase"]), 1.0)
		var hold := wait
		var move := (1.0 - wait) * 0.5
		var along := 0.0
		if t < hold * 0.5:
			along = 0.0
		elif t < hold * 0.5 + move:
			along = (t - hold * 0.5) / maxf(move, 0.01)
		elif t < hold + move:
			along = 1.0
		else:
			along = 1.0 - (t - hold - move) / maxf(move, 0.01)
		var offset: Vector3 = platform["offset"]
		var before := model.global_position
		var stood := _stands_on(platform, body.global_position)
		model.position = (platform["rest"] as Vector3) + offset * clampf(along, 0.0, 1.0)
		if stood:
			_carry(platform, body, before)


## Moves a Toon along with what they stand on. On the way up their feet are kept clear
## of the top, or it would hold them and they could not walk.
func _carry(item: Dictionary, body: Node3D, before: Vector3) -> void:
	var model: Node3D = item["model"]
	var step := model.global_position - before
	body.global_position += step
	if step.y > 0.0:
		var top := (model.global_transform * (item["space"] as AABB)).end.y
		body.global_position.y = maxf(body.global_position.y, top + _CLEAR)


## True while a Toon's feet are on top of a platform or a stomper's head.
func _stands_on(platform: Dictionary, feet: Vector3) -> bool:
	var space: AABB = platform["space"]
	var world := (platform["model"] as Node3D).global_transform * space
	return (
		feet.x > world.position.x - 0.3 and feet.x < world.end.x + 0.3
		and feet.z > world.position.z - 0.3 and feet.z < world.end.z + 0.3
		and absf(feet.y - world.end.y) < _STAND
	)


func _model_box(model: Node3D) -> AABB:
	var found := AABB()
	if model == null:
		return found
	var into := model.global_transform.affine_inverse()
	for child: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box := into * mesh.global_transform * mesh.get_aabb()
		found = box if found.size == Vector3.ZERO else found.merge(box)
	return found


func _poll_movers(delta: float) -> void:
	for mover in _movers:
		var node: Node3D = mover["node"]
		var target: Vector3 = mover["target"]
		var rest: Vector3 = mover["rest"]
		if node == null:
			continue
		if mover.has("off"):
			if float(mover["turn"]) != 0.0:
				continue
			var open := target if bool(mover["far"]) else rest
			node.position = open if bool(mover["quiet"]) else node.position.move_toward(open, 9.0 * delta)
			continue
		var go := float(mover["go"])
		var back := float(mover["back"])
		var wait_a := float(mover["wait_a"])
		var wait_b := float(mover["wait_b"])
		var total := maxf(go + back + wait_a + wait_b, 0.2)
		var t := fposmod(_time + float(mover["shift"]) * total, total)
		if float(mover["turn"]) != 0.0:
			var turned := minf(t / maxf(go, 0.01), 1.0)
			if t > go + wait_b:
				turned = maxf(1.0 - (t - go - wait_b) / maxf(back, 0.01), 0.0)
			# The room has Z up.
			node.rotation.z = deg_to_rad(float(mover["turn"])) * turned
		elif t < go:
			node.position = rest.lerp(target, t / maxf(go, 0.01))
		elif t < go + wait_b:
			node.position = target
		elif t < go + wait_b + back:
			node.position = target.lerp(rest, (t - go - wait_b) / maxf(back, 0.01))
		else:
			node.position = rest


func _poll_goons(toon: Node, here: Vector3, delta: float) -> void:
	for goon in _goons:
		var node: Node3D = goon["node"]
		var points: PackedVector3Array = goon["points"]
		if node == null:
			continue
		if goon.has("off"):
			goon["fallen"] = float(goon["fallen"]) + delta
			_look.pose(goon.get("mesh"), "collapse", float(goon["fallen"]), false)
			continue
		if points.size() < 2:
			continue
		goon["stun"] = maxf(float(goon.get("stun", 0.0)) - delta, 0.0)
		var crown := node.global_position + Vector3.UP * (1.8 * maxf(float(goon.get("scale", 1.0)), 0.5))
		if here.distance_to(crown) < 1.3:
			goon["stun"] = 4.0
		if float(goon["stun"]) > 0.0:
			continue
		var speed := float(goon["speed"])
		# Everyone sees a Goon at the same place on its round. One that was stunned is
		# behind, and hurries until it has caught up.
		var length := float(goon["length"])
		var behind := fposmod(_time * speed - float(goon["walked"]), length)
		var pace := minf(behind, speed * _GOON_RUSH * delta) if behind < length * 0.5 else 0.0
		if not goon.has("begun"):
			goon["begun"] = true
			pace = behind
		goon["walked"] = fposmod(float(goon["walked"]) + pace, length)
		_put_goon(goon, node, points)
		if pace > 0.0:
			_look.walk(goon.get("mesh"), speed, float(goon["scale"]), delta)
		if node.global_position.distance_to(here) > float(goon["radius"]):
			continue
		var forward := node.global_transform.basis.y
		forward.y = 0.0
		var toward := here - node.global_position
		toward.y = 0.0
		if forward.length_squared() < 0.001 or toward.length_squared() < 0.001:
			continue
		if forward.normalized().dot(toward.normalized()) < cos(deg_to_rad(float(goon["fov"]) * 0.5)):
			continue
		if toon.has_method("squish"):
			toon.call("squish", int(goon["strength"]))


## Puts a Goon where it is on its round, facing the way it goes. Path points live in
## the path node's panda axes: Z is up.
func _put_goon(goon: Dictionary, node: Node3D, points: PackedVector3Array) -> void:
	var gone := float(goon["walked"])
	for index: int in points.size():
		var next := points[(index + 1) % points.size()]
		var step := next - points[index]
		var leg := step.length()
		if gone < leg:
			node.position = points[index] + step * (gone / leg)
			node.rotation = Vector3(0.0, 0.0, atan2(-step.x, step.y))
			return
		gone -= leg


func _round_length(points: PackedVector3Array) -> float:
	var length := 0.0
	for index: int in points.size():
		length += points[index].distance_to(points[(index + 1) % points.size()])
	return maxf(length, 0.1)


## LawbotOfficeLobby_Lights00 entity 100016. rewardPerGrab is 42. The shipped
## room kept the marker and left the tank off, so this copies the gag tank
## already standing beside it.
func _lights_barrel(piece: Node3D, room_id: int) -> void:
	if room_id != 12:
		return
	var node := _find(piece, "ent-100016")
	if node == null:
		return
	if _find(node, "gagTank") == null:
		var donor := _find(piece, "ent-100017")
		var tank := _find(donor, "gagTank") if donor != null else null
		if tank == null:
			return
		var copy := tank.duplicate() as Node3D
		if copy == null:
			return
		node.add_child(copy)
	_LABEL.dress(node, "beanBarrel", 0, 0)
	_barrels.append({
		"node": node,
		"kind": "beanBarrel",
		"spec": {"rewardPerGrab": 42},
		"used": false,
		"track": 0,
	})


func _poll_barrels(toon: Node, here: Vector3) -> void:
	for barrel in _barrels:
		if bool(barrel["used"]):
			continue
		var node: Node3D = barrel["node"]
		if node.global_position.distance_to(here) > 2.4:
			continue
		if barrel.has("cell") and not bool(_locks.call("is_clear", int(barrel["cell"]))):
			continue
		barrel["used"] = true
		node.visible = false
		var spec: Dictionary = barrel["spec"]
		var reward := int(spec.get("rewardPerGrab", 1))
		if str(barrel["kind"]) == "healBarrel":
			if toon.has_method("heal"):
				toon.call("heal", reward)
			continue
		if str(barrel["kind"]) == "beanBarrel":
			_BEANS.add_beans(reward * int(_HOLIDAYS.bean_scale("barrel")))
			continue
		var loadout: Variant = toon.call("battle_loadout") if toon.has_method("battle_loadout") else null
		if loadout == null or not loadout.has_method("purchase"):
			continue
		var level := int(spec.get("gagLevel", 0))
		var track := int(barrel.get("track", 0))
		for _grab in maxi(reward, 1):
			if track < 0 or int(loadout.call("purchase", track, level)) <= 0:
				break


## BattleBlocker's sphere is not a wall. Walking into it starts that row's battle.
func _poll_blockers(here: Vector3) -> void:
	var cogs := get_parent().get_node_or_null("StreetSuits")
	var fight := get_parent().get_node_or_null("StreetFight")
	if cogs == null or not cogs.has_method("cell_clear"):
		return
	for blocker in _blockers:
		if bool(blocker["open"]):
			continue
		if not bool(cogs.call("cell_clear", int(blocker["piece"]), int(blocker["cell"]))):
			var node := blocker["node"] as Node3D
			if fight != null and node != null and node.is_visible_in_tree() and node.to_local(here).length() <= float(blocker["radius"]):
				fight.call("touch_cell", int(blocker["cell"]), int(blocker["piece"]))
			continue
		blocker["open"] = true


func _make_door(node: Node3D, piece_index: int, spec: Dictionary) -> Dictionary:
	var locks: Array[Dictionary] = []
	var shut: Array[int] = []
	for index: int in 4:
		var event_id := int(spec.get("unlock%dEvent" % index, 0))
		var opened := int(spec.get("isLock%dUnlocked" % index, 0)) == 1 or event_id == 0
		locks.append({"event": event_id, "open": opened})
		if not opened:
			shut.append(index)
	_DOOR.dress(node, shut)
	return {"piece": piece_index, "node": node, "locks": locks, "opened": false}


func _head_box(model: Node3D) -> AABB:
	var found := AABB()
	if model == null:
		return found
	for child in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null or not String(mesh.name).to_lower().begins_with("head"):
			continue
		var space := mesh.transform
		var up := mesh.get_parent()
		while up != model:
			if up is Node3D:
				space = (up as Node3D).transform * space
			up = up.get_parent()
		var box := space * mesh.get_aabb()
		found = box if found.size == Vector3.ZERO else found.merge(box)
	return found


func _make_stomper(node: Node3D, spec: Dictionary) -> Dictionary:
	var model := _find_loose(node, "stomp-model")
	return {
		"model": model,
		"head": _head_box(model),
		"space": _head_box(model),
		"under": false,
		"solid": true,
		"last": 0.0,
		"rest": model.position.y if model != null else 0.0,
		"period": float(spec.get("period", 4.0)),
		"phase": float(spec.get("phaseShift", 0.0)),
		"range": float(spec.get("range", 8.0)),
		"motion": int(spec.get("motion", 3)),
		"damage": _harm(int(spec.get("damage", 10))),
	}


func _make_platform(node: Node3D, spec: Dictionary) -> Dictionary:
	var model := _find_loose(node, "platform-move")
	var offset: Array = spec.get("offset", [0, 0, 0])
	return {
		"model": model,
		"rest": model.position if model != null else Vector3.ZERO,
		"offset": Vector3(float(offset[0]), float(offset[1]), float(offset[2])) if offset.size() >= 3 else Vector3.ZERO,
		"period": float(spec.get("period", 4.0)),
		"wait": float(spec.get("waitPercent", 0.1)),
		"phase": float(spec.get("phaseShift", 0.0)),
		"space": _model_box(model),
	}


func _make_mover(piece: Node3D, spec: Dictionary) -> Dictionary:
	var moved := _find(piece, "ent-%d" % int(spec.get("entity2Move", 0)))
	var target := _find(piece, "ent-%d" % int(spec.get("moveTarget", 0)))
	var rest := moved.position if moved != null else Vector3.ZERO
	var goal := rest
	if moved != null and target != null:
		goal = moved.global_transform.affine_inverse() * target.global_position
		goal = moved.position + (target.global_position - moved.global_position)
		if moved.get_parent() == target.get_parent():
			goal = target.position
		else:
			var parent := moved.get_parent() as Node3D
			goal = parent.to_local(target.global_position) if parent != null else target.position
	return {
		"node": moved,
		"rest": rest,
		"target": goal,
		"go": float(spec.get("pos0Move", 2.0)),
		"back": float(spec.get("pos1Move", 2.0)),
		"wait_a": float(spec.get("pos0Wait", 0.0)),
		"wait_b": float(spec.get("pos1Wait", 3.0)),
		"shift": float(spec.get("shift", 0.0)),
	}


func _make_goon(piece: Node3D, node: Node3D, spec: Dictionary) -> Dictionary:
	var mesh := _dress_goon(node, str(spec.get("goonType", "sg")))
	var points := _goon_points(piece, node)
	var id := int(spec.get("id", 0))
	if _rounds.has(id):
		points.clear()
		for spot: Array in _rounds[id]:
			points.append((node.get_parent() as Node3D).to_local(piece.global_transform * Vector3(float(spot[0]), 0.0, float(spot[1]))))
	var scale := 1.0
	var raw: Variant = spec.get("scale", 1.0)
	if raw is float or raw is int:
		scale = float(raw)
	return {
		"node": node,
		"mesh": mesh,
		"points": points,
		"walked": 0.0,
		"length": _round_length(points),
		"speed": float(spec.get("velocity", 4.0)),
		"radius": float(spec.get("attackRadius", 15.0)),
		"fov": float(spec.get("hFov", 70.0)),
		"strength": _harm(int(spec.get("strength", 15))),
		"scale": scale,
		"stun": 0.0,
	}


func _goon_points(piece: Node3D, node: Node3D) -> PackedVector3Array:
	var points := PackedVector3Array()
	var master := node.get_parent() as Node3D
	if master == null or not str(master.name).begins_with("ent-"):
		return points
	var record := _entity(piece, int(str(master.name).trim_prefix("ent-")))
	var scale := float(record.get("pathScale", 1.0))
	var used_targets := false
	for index in 8:
		var target_id := int(record.get("pathTarget%d" % index, 0))
		if target_id == 0:
			continue
		var target := _find(piece, "ent-%d" % target_id)
		if target == null:
			continue
		points.append(master.to_local(target.global_position) * scale)
		used_targets = true
	if used_targets:
		return points
	# PathEntity walks GoonPathData.Paths['lawOfficeStage'][pathIndex].
	var table: Dictionary = _RUN.book().get("paths", {})
	var raw: Variant = table.get(str(int(record.get("pathIndex", -1))), [])
	if raw is Array:
		for item in raw:
			if item is Array and (item as Array).size() >= 3:
				var row: Array = item
				points.append(Vector3(float(row[0]), float(row[1]), float(row[2])) * scale)
	return points


func _entity(piece: Node3D, ent_id: int) -> Dictionary:
	var rooms: Dictionary = _RUN.book().get("rooms", {})
	var room_spec: Variant = rooms.get(str(int(piece.get_meta("room", 0))), {})
	if not (room_spec is Dictionary):
		return {}
	for ent in (room_spec as Dictionary).get("entities", []):
		if ent is Dictionary and int((ent as Dictionary).get("id", 0)) == ent_id:
			return ent
	return {}


## The room file numbers its Goons' joints, so the walk cannot find them. The
## Goon the other facilities use goes in its place.
func _dress_goon(node: Node3D, goon_type: String) -> Node3D:
	var packed := load("res://assets/cog_hq/goon.glb") as PackedScene
	var mesh: Node3D = null if packed == null else packed.instantiate() as Node3D
	if mesh == null:
		_hide_hat(node, goon_type)
		return null
	for child in node.get_children():
		if String(child.name).begins_with("Cog_Goonie") and child is Node3D:
			(child as Node3D).visible = false
	mesh.name = "Goon"
	node.add_child(mesh)
	_LOOK.stand(mesh, true, 1.0, goon_type)
	return mesh


func _hide_hat(node: Node, goon_type: String) -> void:
	var hidden := "hard_hat" if goon_type == "sg" else "security_hat"
	_hide_named(node, hidden)


func _hide_named(node: Node, piece: String) -> void:
	var node_name := str(node.name).to_lower()
	if node_name == piece or node_name.begins_with(piece):
		if node is Node3D:
			(node as Node3D).visible = false
	for child in node.get_children():
		_hide_named(child, piece)


func _solid(node: Node3D, spec: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = "OfficeSolid"
	node.add_child(body)
	var shape := CollisionShape3D.new()
	if str(spec.get("solidType", "sphere")) == "tube":
		var cylinder := CylinderShape3D.new()
		cylinder.radius = float(spec.get("radius", 1.0))
		cylinder.height = float(spec.get("length", 1.0))
		shape.shape = cylinder
		shape.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	else:
		var sphere := SphereShape3D.new()
		sphere.radius = float(spec.get("radius", 1.0))
		shape.shape = sphere
	body.add_child(shape)


## The cone of light from a camera down to the floor: one foot round and one foot tall
## until it is stretched to fit. It fades toward the floor.
func _beam(node: Node3D) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.name = "CameraBeam"
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: int in _CONE_SIDES:
		tool.set_color(Color(_LIGHT_RED, 0.3))
		tool.add_vertex(Vector3.UP)
		for edge: int in [side, side + 1]:
			var angle := TAU * edge / _CONE_SIDES
			tool.set_color(Color(_LIGHT_RED, 0.08))
			tool.add_vertex(Vector3(cos(angle), 0.0, sin(angle)))
	mesh.mesh = tool.commit()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh.set_meta("not_solid", true)
	mesh.visible = false
	node.add_child(mesh)
	return mesh


## The red light a camera throws on the floor. It is as wide as the camera can see, so
## a Toon can keep out of it.
func _floor_light(node: Node3D, radius: float) -> MeshInstance3D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.8, 0.9, 0.96, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.55), Color(1, 1, 1, 1.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	var spot := GradientTexture2D.new()
	spot.gradient = fade
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(1.0, 0.5)
	spot.width = 256
	spot.height = 256
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_texture = spot
	paint.albedo_color = Color(_LIGHT_RED, 0.75)
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * radius * 2.0
	var light := MeshInstance3D.new()
	light.name = "CameraLight"
	light.mesh = sheet
	light.material_override = paint
	light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	light.set_meta("not_solid", true)
	# The room has Z up, which is the way the sheet faces.
	light.position = Vector3(0.0, 0.0, 0.12)
	node.add_child(light)
	return light


func _draw_grid(laser: Dictionary) -> void:
	var mesh: MeshInstance3D = laser["mesh"]
	var cols := int(laser["cols"])
	var rows := int(laser["rows"])
	var sx := float(laser["sx"])
	var sy := float(laser["sy"])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var signs := SurfaceTool.new()
	signs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var signed := false
	var gap := minf(sx / cols, sy / rows) * 0.04
	var grid: Array = laser["grid"]
	for x in cols:
		for y in rows:
			var x0 := sx * float(x) / float(cols)
			var x1 := sx * float(x + 1) / float(cols)
			var y0 := sy * float(y) / float(rows)
			var y1 := sy * float(y + 1) / float(rows)
			var symbol := int(grid[x][y])
			_quad(tool, x0 + gap, x1 - gap, y0 + gap, y1 - gap, _color(symbol))
			var picture := symbol - 1 if symbol > 0 and symbol < 9 else int(_PICTURES.get(symbol, -1))
			if picture < 0:
				continue
			signed = true
			# A square one in the middle, the right way up for a Toon walking in.
			var half := minf(x1 - x0, y1 - y0) * 0.36
			var middle := Vector2(x0 + x1, y0 + y1) * 0.5
			var ink := Color(1.0, 0.3, 0.25) if symbol == 12 else Color.WHITE
			_quad(signs, middle.x - half, middle.x + half, middle.y - half, middle.y + half, ink, picture)
	var made := tool.commit()
	made.surface_set_material(0, _laser_paint(null))
	if signed:
		made = signs.commit(made)
		made.surface_set_material(1, _laser_paint(_SYMBOLS))
	mesh.mesh = made


## The squares glow by themselves, and show from both sides.
static func _laser_paint(picture: Texture2D) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = picture
	paint.vertex_color_use_as_albedo = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.render_priority = 0 if picture == null else 1
	return paint


func _quad(tool: SurfaceTool, x0: float, x1: float, y0: float, y1: float, color: Color, picture := 0) -> void:
	var z := 0.08
	var corner := Vector2(picture % 4, picture / 4) * 0.25
	for spot: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_color(color)
		tool.set_uv(corner + Vector2(spot.x, 1.0 - spot.y) * 0.25)
		tool.add_vertex(Vector3(lerpf(x0, x1, spot.x), lerpf(y0, y1, spot.y), z))


func _color(symbol: int) -> Color:
	match symbol:
		10, 11:
			return Color(0.85, 0.15, 0.15, 0.85)
		12:
			return Color(0.05, 0.05, 0.05, 0.9)
		13:
			return Color(0.15, 0.8, 0.25, 0.85)
		14:
			return Color(0.95, 0.85, 0.2, 0.85)
		15:
			return Color(0.25, 0.35, 0.95, 0.85)
		16:
			return Color(0.95, 0.35, 0.1, 0.85)
		17:
			return Color(0.3, 0.75, 0.95, 0.85)
		0:
			return Color(0.15, 0.15, 0.2, 0.28)
		_:
			return Color(0.9, 0.9, 0.85, 0.8)


func _roll_won(grid: Array, cols: int, rows: int) -> bool:
	var red := 0
	var green := 0
	for x in cols:
		for y in rows:
			var symbol := int(grid[x][y])
			if symbol == 10:
				red += 1
			elif symbol == 13:
				green += 1
	return red == 0 or green == 0


func _drag_row(grid: Array, cols: int, rows: int, symbol: int) -> bool:
	for x in cols:
		var run := 0
		for y in rows:
			run = run + 1 if int(grid[x][y]) == symbol else 0
			if run >= 3:
				return true
	for y in rows:
		var run := 0
		for x in cols:
			run = run + 1 if int(grid[x][y]) == symbol else 0
			if run >= 3:
				return true
	return false


func _clear_symbol(grid: Array, cols: int, rows: int, symbol: int) -> void:
	for x in cols:
		for y in rows:
			if int(grid[x][y]) == symbol:
				grid[x][y] = 0


func _clear_drag(grid: Array, cols: int, rows: int, symbol: int) -> void:
	if _drag_row(grid, cols, rows, symbol):
		_clear_symbol(grid, cols, rows, symbol)


func _drag_won(grid: Array, cols: int, rows: int) -> bool:
	for x in cols:
		for y in rows:
			var symbol := int(grid[x][y])
			if symbol == 16 or symbol == 13 or symbol == 17:
				return false
	return true


func _mines_won(grid: Array, cols: int, rows: int) -> bool:
	for x in cols:
		for y in rows:
			if int(grid[x][y]) == 10:
				return false
	return true


func _reveal(grid: Array, hidden: Array, cols: int, rows: int, x: int, y: int) -> void:
	if int(grid[x][y]) != 10:
		return
	var count := _neighbors(hidden, cols, rows, x, y)
	grid[x][y] = count
	if count != 0:
		return
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var nx := x + int(dx)
			var ny := y + int(dy)
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				continue
			_reveal(grid, hidden, cols, rows, nx, ny)


func _neighbors(hidden: Array, cols: int, rows: int, x: int, y: int) -> int:
	var count := 0
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var nx := x + int(dx)
			var ny := y + int(dy)
			if nx < 0 or ny < 0 or nx >= cols or ny >= rows:
				continue
			if int(hidden[nx][ny]) == 12:
				count += 1
	return count


func _cycle_avoid(laser: Dictionary) -> void:
	var grid: Array = laser["grid"]
	for x in int(laser["cols"]):
		for y in int(laser["rows"]):
			var symbol := int(grid[x][y])
			if symbol == 0:
				grid[x][y] = 0 if randi() % 2 == 0 else 14
			elif symbol == 14:
				grid[x][y] = 12
			elif symbol == 12:
				grid[x][y] = 0
	_draw_grid(laser)


func _game_name(game: String) -> String:
	match game:
		"MineSweeper":
			return "Skull Finder!"
		"Roll":
			return "Matching"
		"Avoid":
			return "Avoid the Skulls"
		"Drag":
			return "Drag three of a color in a row"
		_:
			return "Unknown Game"


func _press(node: Node3D, down: bool) -> void:
	var button := _find_loose(node, "button")
	if button == null:
		return
	if not button.has_meta("up_y"):
		button.set_meta("up_y", button.position.y)
	button.position.y = float(button.get_meta("up_y")) - (0.15 if down else 0.0)


func _find_loose(node: Node, piece: String) -> Node3D:
	if node == null:
		return null
	var node_name := str(node.name)
	if node_name == piece or node_name.begins_with(piece):
		if node is Node3D:
			return node as Node3D
	for child in node.get_children():
		var found := _find_loose(child, piece)
		if found != null:
			return found
	return null


func _find(node: Node, node_name: String) -> Node3D:
	if node is Node3D and str(node.name) == node_name:
		return node as Node3D
	for child in node.get_children():
		var found := _find(child, node_name)
		if found != null:
			return found
	return null


func _toon() -> Node:
	var host := get_parent()
	if host == null:
		return null
	return host.get_node_or_null("PlaygroundToon")


func _feet() -> Node3D:
	var host := get_parent()
	if host == null:
		return null
	var body := host.get_node_or_null("Player")
	if body is Node3D:
		return body as Node3D
	return null


func _toon_script() -> Node:
	return _toon()


func _once(path: String) -> void:
	var stream := ToonAudio.stream(path)
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
