class_name HouseEditor
extends Node

## houseDesign. Decorate opens one panel with the attic, the room, the walls and
## the trash. Everything else on the screen is put away until the Toon is done.
## Drag a piece across the floor. Paintings stick to the wall and roll by 22.5
## degrees. Floor pieces turn by the same step. A table item sits on a table.
## Throw Away sends an attic item to the trash instead of placing it.
## A window fills the first open hole in the room on view.
## Walking keys slide the view, and so does dragging a piece to the edge of the
## screen. Other Room jumps to the bedroom and back.
## The camera walks camPosList, starting at the 50-unit shot, and turns in
## 90 degree steps. Dragging the view turns that same heading, and the wheel
## steps the four heights. Grid rounds the floor the way ROUND_TO does, and it
## starts at 1. The door blocker is the original sphere on the interior door.
## Rugs and paintings ignore it, and they ignore other furniture, because
## their wall mask does not include FurnitureSideBitmask. A floor piece
## tests the six footprint segments against walls, the door sphere, and
## the four side faces collisionTest builds. A hit pushes the piece out.
## If it still overlaps, the move returns to the last clear pose.

const _FURNITURE := preload("res://scenes/interiors/house_furniture.gd")
const _LAYOUT := preload("res://scenes/interiors/house_layout.gd")
const _SURFACES := preload("res://scenes/interiors/house_surfaces.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _DOORS := preload("res://scenes/interiors/house_door.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _ISSUE := "res://assets/catalog/issue.json"
const _SLOT_ODDS := preload("res://scenes/slots/slot_odds.gd")
const _CASINO := preload("res://scenes/slots/slot_prizes.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _UP_HOUSE := preload("res://scenes/interiors/house_upstairs.gd")
const _PANEL := preload("res://scenes/interiors/house_panel.gd")
const _TURN := 22.5
## makeDoorBlocker. Panda (-12, -33, 0) lands on the interior door after the
## Z-up export. The radius is the original CollisionSphere.
const _DOOR := Vector2(-12.0, 33.0)
const _DOOR_RADIUS := 7.5
const _GRID := 1.0
const _BACK: Array[float] = [20.0, 20.0, 15.0, 10.0]
const _UP: Array[float] = [20.0, 30.0, 40.0, 50.0]
## The middle of the front room and of the bedroom behind the arch, and the
## window holes in each, the clearest wall first.
const _ROOMS: Array[Vector3] = [Vector3(-1.5, 0.4, 12.0), Vector3(-12.5, 0.4, -14.0), Vector3(-1.5, _UP_HOUSE.LIFT + 0.4, 12.0)]
const _ROOM_SPLIT := -2.0
const _HOLES: Array[Array] = [[0, 5, 4], [2, 1, 3], [6, 7, 8, 11, 9, 10, 12]]
## Furniture stays this far from the ways through to the stairs.
const _ARCH_RADIUS := 3.6
const _PAN := 18.0
const _PAPER: Array[String] = ["wallpaper", "flooring", "moulding", "wainscoting"]
## LocalToon.loadFurnitureGui. The attic card sits at (-1.19, 0.33) with scale 0.04.
const _KINDS: Array[String] = ["Walls", "Floor", "Top Trim", "Panelling"]

var _host: Node
var _editing := false
var _root: Node3D
var _selected: Node3D
var _held := ""
var _dragging := false
var _looking := false
var _focus := Vector3.ZERO
var _cam_index := 3
var _cam_heading := 0.0
var _bounds := AABB()
var _names: Dictionary = {}
var _ask_ok := Callable()
var _move: Button
var _layer: CanvasLayer
var _panel: Control
var _done: Button
var _held_bar: Control
var _view_bar: Control
var _grid_button: Button
var _turns: Array[Button] = []
var _grid := _GRID
var _ask: Control
var _ask_words := ""
var _ask_buttons: Array[Button] = []
var _k := 1.0
var _rids: Array[RID] = []
var _pointer := Vector2.ZERO


func open_house(host: Node) -> void:
	_host = host
	var scene := host.get_parent() as Node3D
	if scene == null:
		return
	_root = scene.get_node_or_null("OrderedFurniture") as Node3D
	_bounds = _measure(scene)
	_focus = _ROOMS[0]
	_load_names()
	_build()


func holds_camera() -> bool:
	return _editing


func aim(camera: Camera3D) -> void:
	if camera == null or not _editing:
		return
	var yaw := deg_to_rad(_cam_heading)
	var offset := Vector3(sin(yaw), 0.0, cos(yaw)) * _BACK[_cam_index]
	camera.global_position = _focus + Vector3(0.0, _UP[_cam_index], 0.0) + offset
	camera.look_at(_focus, Vector3.UP)
	# The panel covers the left of the window, so the room sits in what is left.
	var view := get_viewport().get_visible_rect().size
	var tall := camera.global_position.distance_to(_focus) * tan(deg_to_rad(camera.fov * 0.5))
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		tall *= view.y / view.x
	camera.global_position -= camera.global_basis.x * tall * (_panel.position.x + _panel.size.x) / view.y


func _build() -> void:
	_move = _BUTTON.make(_hud(), "", "Decorate", _LOOK.ORANGE, _toggle, "Move furniture and change the walls")
	_layer = CanvasLayer.new()
	_layer.name = "Decorating"
	_layer.layer = 101  # Over the frame rate panel.
	_layer.visible = false
	add_child(_layer)
	_panel = _PANEL.new() as Control
	_panel.set("picked", _picked)
	_panel.set("turned", _refresh)
	_layer.add_child(_panel)
	_done = _BUTTON.make(_layer, "yes", "Done", _LOOK.GREEN, _toggle)
	_held_bar = _bar()
	_turns = [
		_BUTTON.make(_held_bar, "", "Turn Left", _LOOK.BLUE, _turn_piece.bind(-1.0)) as Button,
		_BUTTON.make(_held_bar, "", "Turn Right", _LOOK.BLUE, _turn_piece.bind(1.0)) as Button,
	]
	_BUTTON.make(_held_bar, "", "To Attic", _LOOK.ORANGE, _send_attic)
	_BUTTON.make(_held_bar, "", "Throw Away", _LOOK.RED, _send_trash)
	_held_bar.draw.connect(_draw_held)
	_view_bar = _bar()
	_BUTTON.make(_view_bar, "", "Closer", _LOOK.TEAL, _zoom.bind(-1))
	_BUTTON.make(_view_bar, "", "Farther", _LOOK.TEAL, _zoom.bind(1))
	_BUTTON.make(_view_bar, "", "Spin Left", _LOOK.TEAL, _orbit.bind(-1.0))
	_BUTTON.make(_view_bar, "", "Spin Right", _LOOK.TEAL, _orbit.bind(1.0))
	_BUTTON.make(_view_bar, "", "Next Room", _LOOK.PURPLE, _other_room, "The bedroom, and then upstairs")
	_grid_button = _BUTTON.make(_view_bar, "", "Grid On", _LOOK.PURPLE, _toggle_grid, "Line furniture up in steps of one")
	_view_bar.draw.connect(_draw_view)
	_ask = _bar()
	_ask.draw.connect(_draw_ask)
	_ask.visible = false
	_ask_buttons = [
		_BUTTON.make(_ask, "yes", "OK", _LOOK.GREEN, _ask_yes) as Button,
		_BUTTON.make(_ask, "no", "Cancel", _LOOK.RED, _ask_no) as Button,
	]
	get_viewport().size_changed.connect(_dock)
	_dock()


func _bar() -> Control:
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(bar)
	return bar


func _draw_view() -> void:
	_LOOK.ART.blob(_view_bar, Rect2(Vector2.ZERO, _view_bar.size), 16.0 * _k, Color(0.1, 0.07, 0.03, 0.55), Color(0.1, 0.07, 0.03, 0.55))


func _draw_held() -> void:
	var area := Rect2(Vector2.ZERO, _held_bar.size)
	_LOOK.ART.blob(_held_bar, area, 16.0 * _k, Color(0.55, 0.32, 0.12), Color(0.55, 0.32, 0.12))
	_LOOK.ART.blob(_held_bar, area.grow(-3.0 * _k), 13.0 * _k, Color(1.0, 0.98, 0.91), Color(0.98, 0.9, 0.72))
	_LOOK.ART.write(_held_bar, _label(_current()), Vector2(area.size.x * 0.5, 19.0 * _k), int(19.0 * _k), area.size.x - 30.0 * _k, _LOOK.INK, Color(1, 1, 1, 0), 0)


func _draw_ask() -> void:
	var area := Rect2(Vector2.ZERO, _ask.size)
	_LOOK.ART.blob(_ask, area, 18.0 * _k, Color(0.55, 0.32, 0.12), Color(0.55, 0.32, 0.12))
	_LOOK.ART.blob(_ask, area.grow(-4.0 * _k), 14.0 * _k, Color(1.0, 0.98, 0.91), Color(0.98, 0.9, 0.72))
	var lines := _ask_words.split("\n")
	for index in lines.size():
		_LOOK.ART.write(_ask, lines[index], Vector2(area.size.x * 0.5, (34.0 + 26.0 * index) * _k), int(19.0 * _k), area.size.x - 30.0 * _k, _LOOK.INK, Color(1, 1, 1, 0), 0)


func _toggle() -> void:
	if _editing:
		_finish()
	else:
		_begin()


func _begin() -> void:
	if _host == null or _root == null:
		return
	_editing = true
	_layer.visible = true
	(_hud() as CanvasLayer).visible = false
	if _host.has_method("furniture_lock"):
		_host.call("furniture_lock", true)
	var body := _toon_body()
	if body != null:
		_focus = _ROOMS[_room_at(body.global_position)]
	_lift_roof(true)
	_refresh()
	_dock()
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_show_camera()


func _lift_roof(off: bool) -> void:
	var room := _host.get_parent().get_node_or_null("HouseRoom")
	if room != null:
		room.call("lift_roof", off, _upstairs())


func _finish() -> void:
	_dragging = false
	_looking = false
	_select(null)
	_editing = false
	_panel.set("tossing", false)
	_ask.visible = false
	_layer.visible = false
	(_hud() as CanvasLayer).visible = true
	_lift_roof(false)
	_step_clear()
	if _host.has_method("furniture_lock"):
		_host.call("furniture_lock", false)


func _toon_body() -> Node3D:
	return _host.get("_body") as Node3D if _host != null else null


func _upstairs() -> bool:
	return _UP_HOUSE.is_up(_focus)


## The floor being decorated.
func _floor_y() -> float:
	return _bounds.position.y + 0.02 + (_UP_HOUSE.LIFT if _upstairs() else 0.0)


func _room_at(at: Vector3) -> int:
	if _UP_HOUSE.is_up(at):
		return 2
	return 0 if at.z > _ROOM_SPLIT else 1


func _other_room() -> void:
	_select(null)
	_focus = _ROOMS[(_room_at(_focus) + 1) % _ROOMS.size()]
	_lift_roof(true)
	_refresh()
	_show_camera()


## Something on the other floor was picked from the list, so the view goes there.
func _change_floor(at: Vector3) -> void:
	if _UP_HOUSE.is_up(at) == _upstairs():
		return
	_focus.y = _ROOMS[2 if _UP_HOUSE.is_up(at) else 0].y
	_lift_roof(true)


## A piece may have been set down on the toon, who is out of sight while the
## room is being arranged. They come back inside the front door instead.
func _step_clear() -> void:
	var body := _toon_body()
	if body == null or _root == null:
		return
	for child in _root.get_children():
		var piece := child as Node3D
		if piece == null or _flat(piece):
			continue
		var box := _world_box(piece).grow(0.9)
		var at := body.global_position
		if absf(at.y - piece.global_position.y) > 9.0:
			continue
		if at.x < box.position.x or at.x > box.end.x or at.z < box.position.z or at.z > box.end.z:
			continue
		if _UP_HOUSE.is_up(at):
			body.global_position = _UP_HOUSE.UP_ARCH + Vector3(-4.0, 0.2, 0.0)
			return
		var origin := _DOORS.find_origin(_host.get_parent())
		if origin != null:
			var drop: Vector3 = _DOORS.inside_drop(origin)["point"]
			body.global_position = Vector3(drop.x, at.y + 0.1, drop.z)
		return


## Rugs lie flat, paintings hang, and lamps sit on tables. Nobody bumps them.
func _flat(piece: Node3D) -> bool:
	var id := _FURNITURE.item_id(String(piece.get_meta("token", "")))
	return _FURNITURE.is_rug(id) or _FURNITURE.is_painting(id) or _FURNITURE.on_table(id)


func _process(delta: float) -> void:
	# The bank, the wardrobe, the phone and the book each fill the screen.
	_move.visible = not _editing and not bool(_host.get("_locked")) and not _LOOK.reading(_move)
	if not _editing or _ask.visible:
		return
	var push := Vector2.ZERO
	if _dragging:
		# A painting hangs near the top of the view, so the edge would pull the
		# room away from under it.
		if _selected == null or _FURNITURE.is_painting(_FURNITURE.item_id(String(_selected.get_meta("token", "")))):
			return
		var view := get_viewport().get_visible_rect().size
		var rim := view * 0.05
		if _pointer.x < _panel.position.x + _panel.size.x + rim.x * 0.5:
			push.x -= 1.0
		elif _pointer.x > view.x - rim.x:
			push.x += 1.0
		if _pointer.y < rim.y:
			push.y -= 1.0
		elif _pointer.y > view.y - rim.y:
			push.y += 1.0
	else:
		push.x = float(_KEYS.held("right")) - float(_KEYS.held("left"))
		push.y = float(_KEYS.held("back")) - float(_KEYS.held("forward"))
	if push == Vector2.ZERO:
		return
	var yaw := Basis(Vector3.UP, deg_to_rad(_cam_heading))
	var moved := _focus + yaw * Vector3(push.x, 0.0, push.y).normalized() * _PAN * delta
	_look_at_spot(moved)
	if _dragging:
		_drag(_pointer)


func _look_at_spot(at: Vector3) -> void:
	_focus = Vector3(
		clampf(at.x, _bounds.position.x + 2.0, _bounds.end.x - 2.0), _focus.y,
		clampf(at.z, _bounds.position.z + 2.0, _bounds.end.z - 6.0)
	)
	_show_camera()


func _refresh() -> void:
	_FURNITURE.settle()
	var owned := _FURNITURE.owned()
	_rids.clear()
	if _root != null:
		for node in _root.find_children("*", "CollisionObject3D", true, false):
			_rids.append((node as CollisionObject3D).get_rid())
	var built := _host.get_parent().get_node_or_null("HouseRoom/Upstairs") as _UP_HOUSE
	if built != null:
		_rids.append_array(built.other_solids(int(_upstairs())))
	var attic := PackedStringArray()
	var papers := PackedStringArray()
	for token in _attic_tokens(owned):
		if token.get_slice(":", 0) in _PAPER:
			papers.append(token)
		else:
			attic.append(token)
	var room := _room_tokens()
	var trash := _LAYOUT.in_trash(owned)
	var groups: Array[Dictionary] = []
	match int(_panel.get("tab")):
		0:
			groups.append(_pile("", attic))
		1:
			groups.append(_pile("", room))
		2:
			for index in _PAPER.size():
				var kind := _PAPER[index]
				var tokens := PackedStringArray()
				if not bool(_panel.get("tossing")):
					tokens.append(kind + ":own")
				for token in papers:
					if token.begins_with(kind + ":"):
						tokens.append(token)
				if not tokens.is_empty():
					groups.append(_pile(_KINDS[index], tokens))
		3:
			groups.append(_pile("", trash))
	groups = groups.filter(func(group: Dictionary) -> bool: return not (group["rows"] as Array).is_empty())
	var counts: Array[int] = [attic.size(), room.size(), papers.size(), trash.size()]
	_panel.call("fill", groups, counts)
	_show_held()


func _pile(title: String, tokens: PackedStringArray) -> Dictionary:
	var rows: Array[Dictionary] = []
	for token in tokens:
		var kind := token.get_slice(":", 0)
		var row := {"token": token, "name": _label(token)}
		if kind in _PAPER:
			row["paper"] = _SURFACES.swatch(token)
			row["on"] = _SURFACES.in_use(kind, _upstairs()) == token
			row["note"] = "Up now" if bool(row["on"]) else ""
		elif token == _current():
			row["on"] = true
			row["note"] = "Picked up"
		rows.append(row)
	return {"title": title, "rows": rows}


## Something in the panel was clicked.
func _picked(token: String) -> void:
	match int(_panel.get("tab")):
		1:
			_pick_token(token)
			_refresh()
		3:
			_restore(token)
		_:
			_use(token)


func _show_held() -> void:
	var token := _current()
	_held_bar.visible = _editing and token != ""
	for button in _turns:
		button.call("change", "", button.get("words"), _LOOK.BLUE, token.begins_with("window:"))
	_held_bar.queue_redraw()


func _use(token: String) -> void:
	if bool(_panel.get("tossing")):
		_ask_trash(token)
		return
	var kind := token.split(":")[0]
	if kind == "furniture":
		_bring(token)
	elif kind == "window":
		_seat_window(token)
	elif kind in _PAPER:
		_LAYOUT.choose_surface((_SURFACES.UP if _upstairs() else "") + kind, token)
		_SURFACES.apply(_host.get_parent())
		_refresh()


func _bring(token: String) -> void:
	if _root == null or _root.get_node_or_null(token.replace(":", "_")) != null:
		return
	var model := _FURNITURE.make(_FURNITURE.item_id(token))
	if model == null:
		return
	model.name = token.replace(":", "_")
	model.set_meta("token", token)
	_root.add_child(model)
	_FURNITURE.make_solid(model)
	for node in model.find_children("*", "CollisionObject3D", true, false):
		_rids.append((node as CollisionObject3D).get_rid())
	if _FURNITURE.is_painting(_FURNITURE.item_id(token)):
		_hang(model)
		_look_at_spot(model.global_position)
	else:
		_select(model)
		model.global_position = _open_spot(model)
	_FURNITURE.refresh_billboards(_host.get_parent())
	_save(model)
	_select(model)
	_refresh()


func _seat_window(token: String) -> void:
	var slots := _LAYOUT.windows()
	while slots.size() < 13:
		slots.append("")
	var index := _window_slot()
	var vacated: Array[int] = []
	for i in slots.size():
		if slots[i] == token and i != index:
			slots[i] = ""
			vacated.append(i)
	slots[index] = token
	_LAYOUT.set_windows(slots)
	_FURNITURE.fill_window(_host.get_parent(), index, token)
	for hole in vacated:
		_FURNITURE.fill_window(_host.get_parent(), hole, "")
	_SURFACES.apply(_host.get_parent())
	_refresh()


## The first open hole in the room on view. When every hole there has a window,
## the new one takes the place of the first.
func _window_slot() -> int:
	var slots := _LAYOUT.windows()
	var holes: Array = _HOLES[_room_at(_focus)]
	for hole: int in holes:
		if hole >= slots.size() or slots[hole].is_empty():
			return hole
	return holes[0]


## Starting in the middle of the view and working outward, the first patch of
## floor this piece fits on without touching anything.
func _open_spot(piece: Node3D) -> Vector3:
	var floor_y := _floor_y()
	var middle := _snap(Vector3(_focus.x, floor_y, _focus.z))
	for ring in 9:
		var count := maxi(ring * 8, 1)
		for step in count:
			var turn := TAU * float(step) / float(count)
			var at := _snap(middle + Vector3(sin(turn), 0.0, cos(turn)) * float(ring) * 2.0)
			if _is_open(piece, at):
				return at
	return middle


func _is_open(piece: Node3D, at: Vector3) -> bool:
	var space := piece.get_world_3d().direct_space_state
	var eye := Vector3(_focus.x, at.y + 1.0, _focus.z)
	var query := PhysicsRayQueryParameters3D.create(eye, at + Vector3(0.0, 1.0, 0.0))
	query.collision_mask = 1
	query.exclude = _rids
	if eye.distance_to(at) > 1.5 and not space.intersect_ray(query).is_empty():
		return false
	var mine := _world_box(piece)
	mine.position += at - piece.global_position
	var id := _FURNITURE.item_id(String(piece.get_meta("token", "")))
	if not _FURNITURE.is_rug(id):
		for child in _root.get_children():
			var other := child as Node3D
			if other == null or other == piece or not other.visible:
				continue
			var other_id := _FURNITURE.item_id(String(other.get_meta("token", "")))
			if _FURNITURE.is_rug(other_id) or _FURNITURE.is_painting(other_id):
				continue
			var theirs := _world_box(other).grow(0.2)
			if mine.position.x < theirs.end.x and mine.end.x > theirs.position.x and mine.position.z < theirs.end.z and mine.end.z > theirs.position.z:
				return false
	return _collect(piece, _world_pts(_pose(piece, at), _foot_corners(piece)), not _FURNITURE.is_rug(id), false).is_empty()


## Hangs a painting on the wall across from the camera, clear of the windows,
## the arch, and the other paintings.
func _hang(piece: Node3D) -> void:
	var yaw := Basis(Vector3.UP, deg_to_rad(_cam_heading))
	var best := {}
	for slide: float in [4.0, 8.0, 12.0, 0.0, -4.0, -8.0, -12.0]:
		var from := _focus + yaw * Vector3(slide, 0.0, 0.0)
		from.y = _floor_y() + 6.0
		var hit := _wall_ray(from, yaw * Vector3(0.0, 0.0, -1.0))
		if hit.is_empty() or String((hit["collider"] as Node).name).begins_with("windowcut") or _UP_HOUSE.on_window(hit["position"] as Vector3):
			continue
		var crowded := false
		for child in _root.get_children():
			var other := child as Node3D
			if other != null and other != piece and other.global_position.distance_to(hit["position"] as Vector3) < 3.0 and _FURNITURE.is_painting(_FURNITURE.item_id(String(other.get_meta("token", "")))):
				crowded = true
		if crowded:
			continue
		if best.is_empty() or _focus.distance_to(hit["position"]) < _focus.distance_to(best["position"]) - 6.0:
			best = hit
	if best.is_empty():
		piece.global_position = Vector3(_focus.x, _floor_y() + 6.0, _focus.z)
		return
	var normal: Vector3 = best["normal"]
	piece.global_position = (best["position"] as Vector3) + normal * 0.08
	piece.rotation.y = _wall_yaw(normal)


func _pick_token(token: String) -> void:
	if token.begins_with("window:"):
		_select(null)
		_held = token
		for room in _HOLES.size():
			if _window_index(token) in _HOLES[room]:
				_change_floor(_ROOMS[room])
				_look_at_spot(_ROOMS[room])
		return
	var piece := _piece(token)
	if piece != null:
		_change_floor(piece.global_position)
	_select(piece)
	if piece != null:
		_look_at_spot(piece.global_position)


func _restore(token: String) -> void:
	_confirm("Take this back out of the trash?\nIt goes up to the attic.", _commit_restore.bind(token))


func _send_attic() -> void:
	if _current().is_empty():
		return
	_confirm("Put this away in the attic?", _commit_drop.bind(false))


func _send_trash() -> void:
	var token := _current()
	if token.is_empty():
		return
	_ask_trash(token)


func _ask_trash(token: String) -> void:
	if token.is_empty():
		return
	if token.begins_with("furniture:"):
		var line := _FURNITURE.fixed_line(_FURNITURE.item_id(token))
		if line != "":
			_confirm(line, Callable())
			return
	_confirm("Throw this away?\nIt stays in the trash for a week.", _commit_token.bind(token))


func _commit_restore(token: String) -> void:
	_LAYOUT.restore(token)
	_refresh()


func _commit_drop(to_trash: bool) -> void:
	if to_trash:
		_commit_token(_current())
	else:
		_return_token(_current())


func _commit_token(token: String) -> void:
	if token.is_empty():
		return
	var piece := _piece(token)
	var hole := _window_index(token)
	if _selected == piece:
		_select(null)
	_LAYOUT.trash(token)
	var kind := token.get_slice(":", 0)
	if kind in _PAPER and _LAYOUT.surface(kind) == token:
		_LAYOUT.choose_surface(kind, kind + ":own")
	_FURNITURE.settle()
	if piece != null and is_instance_valid(piece):
		piece.free()
		_FURNITURE.refresh_billboards(_host.get_parent())
	if hole >= 0:
		_FURNITURE.fill_window(_host.get_parent(), hole, "")
	# The house's own walls also have to cover a hole a window left behind.
	if hole >= 0 or token.split(":")[0] in _PAPER:
		_SURFACES.apply(_host.get_parent())
	_refresh()


func _return_token(token: String) -> void:
	if token.is_empty():
		return
	var piece := _piece(token)
	var hole := _window_index(token)
	if _selected == piece:
		_select(null)
	_LAYOUT.forget(token)
	if piece != null and is_instance_valid(piece):
		piece.free()
		_FURNITURE.refresh_billboards(_host.get_parent())
	if hole >= 0:
		_FURNITURE.fill_window(_host.get_parent(), hole, "")
	# The house's own walls also have to cover a hole a window left behind.
	if hole >= 0 or token.split(":")[0] in _PAPER:
		_SURFACES.apply(_host.get_parent())
	_refresh()


func _current() -> String:
	if _selected != null and is_instance_valid(_selected):
		return String(_selected.get_meta("token", ""))
	return _held


func _window_index(token: String) -> int:
	var slots := _LAYOUT.windows()
	for i in slots.size():
		if slots[i] == token:
			return i
	return -1


func _attic_tokens(owned: PackedStringArray) -> PackedStringArray:
	var out := _LAYOUT.in_attic(_FURNITURE.owned_furniture())
	var seated := _LAYOUT.windows()
	var trashed := _LAYOUT.in_trash(owned)
	for token in owned:
		var kind := token.split(":")[0]
		if kind == "furniture" or kind == "trick" or trashed.has(token):
			continue
		if kind == "window" and seated.has(token):
			continue
		if kind != "window" and not (kind in _PAPER):
			continue
		if not out.has(token):
			out.append(token)
	return out


func _zoom(step: int) -> void:
	_cam_index = clampi(_cam_index + step, 0, _BACK.size() - 1)
	_show_camera()


func _orbit(the_sign: float) -> void:
	_cam_heading = fposmod(_cam_heading + 90.0 * the_sign, 360.0)
	_show_camera()


func _show_camera() -> void:
	var camera := _view()
	if camera == null:
		return
	camera.current = true
	aim(camera)


func _confirm(text: String, ok: Callable) -> void:
	_ask_words = text
	_ask_ok = ok
	_ask_buttons[1].visible = ok.is_valid()
	_ask.visible = true
	_dock()
	_ask.queue_redraw()


func _ask_yes() -> void:
	var ok := _ask_ok
	_ask_ok = Callable()
	_ask.visible = false
	if ok.is_valid():
		ok.call()


func _ask_no() -> void:
	_ask_ok = Callable()
	_ask.visible = false


func _turn_piece(the_sign: float) -> void:
	if _selected == null:
		return
	var id := _FURNITURE.item_id(String(_selected.get_meta("token", "")))
	if _FURNITURE.is_painting(id):
		var rolled := rad_to_deg(_selected.rotation.z) + _TURN * -the_sign
		_selected.rotation.z = deg_to_rad(_round_to(rolled, _TURN))
		_save(_selected)
		return
	var before := _selected.rotation.y
	_selected.rotation.y = before + deg_to_rad(_TURN * the_sign)
	var fitted := _fit(_selected.global_position)
	if not bool(fitted.get("ok", false)):
		_selected.rotation.y = before
		return
	_selected.position = _root.to_local(fitted["pos"] as Vector3)
	_save(_selected)


func _unhandled_input(event: InputEvent) -> void:
	if not _editing:
		return
	if event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_WHEEL_UP or click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if click.pressed and not _over_gui():
				_zoom(-1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			get_viewport().set_input_as_handled()
			return
		# The house scene still has the free-fly camera. A right click there
		# captures the pointer, and the next furniture drag uses the screen center.
		if click.button_index == MOUSE_BUTTON_RIGHT:
			get_viewport().set_input_as_handled()
			return
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		if click.pressed:
			_press(click.position)
		else:
			# The room is written down once, when the piece is let go.
			if _dragging and _selected != null and is_instance_valid(_selected):
				_save(_selected)
				_FURNITURE.refresh_billboards(_host.get_parent())
			_dragging = false
			_looking = false
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		_pointer = (event as InputEventMouseMotion).position
		_drag(_pointer)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		var turning := _looking or (motion.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0
		if not turning or _over_gui():
			return
		_cam_heading = fposmod(_cam_heading - motion.screen_relative.x * 0.4, 360.0)
		_show_camera()
		get_viewport().set_input_as_handled()


func _press(screen: Vector2) -> void:
	if _ask.visible or _over_gui():
		return
	var piece := _pick_piece(screen)
	if piece == null:
		_looking = true
		_select(null)
		_refresh()
		return
	_looking = false
	_select(piece)
	_dragging = true
	_pointer = screen
	_refresh()


func _drag(screen: Vector2) -> void:
	if _selected == null or _host == null:
		return
	var camera := _view()
	if camera == null:
		return
	var origin := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var token := String(_selected.get_meta("token", ""))
	var id := _FURNITURE.item_id(token)
	var next := _selected.global_position
	var turned := _selected.rotation.y
	var floor_y := _floor_y()
	if _FURNITURE.is_painting(id):
		var hit := _wall_ray(origin, dir)
		if hit.is_empty():
			return
		var point: Vector3 = hit.position
		var normal: Vector3 = hit.normal
		next = point + normal * 0.08
		next.y = clampf(next.y, floor_y + 3.0, floor_y + 9.0)
		turned = _wall_yaw(normal)
	else:
		var dropped: Variant = _floor_point(origin, dir)
		if dropped == null:
			return
		var at := dropped as Vector3
		at.y = floor_y
		if _FURNITURE.on_table(id):
			var table := _table_at(at)
			if table != null:
				at.y = _top(table)
		next = _snap(at)
		var fitted := _fit(next)
		if not bool(fitted.get("ok", false)):
			return
		next = fitted["pos"] as Vector3
	_selected.position = _root.to_local(next)
	_selected.rotation.y = turned


func _toggle_grid() -> void:
	_grid = 0.0 if _grid > 0.0 else _GRID
	_grid_button.call("change", "", "Grid On" if _grid > 0.0 else "Grid Off", _LOOK.PURPLE if _grid > 0.0 else _LOOK.GREY, false)


func _snap(at: Vector3) -> Vector3:
	if _grid <= 0.0:
		return at
	return Vector3(_round_to(at.x, _grid), at.y, _round_to(at.z, _grid))


func _round_to(value: float, spacing: float) -> float:
	return roundf(value / spacing) * spacing


## collisionTest. The footprint is the tight box, grown 0.1 on the floor,
## with the four corners at height 0.2. Six segments (the edges and both
## diagonals) are tested. Other pieces contribute the four side faces.
func _fit(proposed: Vector3) -> Dictionary:
	if _selected == null:
		return {"ok": false, "pos": proposed}
	var id := _FURNITURE.item_id(String(_selected.get_meta("token", "")))
	var sides := not (_FURNITURE.is_painting(id) or _FURNITURE.is_rug(id))
	var start_pos := _selected.global_position
	var start_xf := _selected.global_transform
	var corners := _foot_corners(_selected)
	var drag := _drag_point(_selected)
	var xf := _pose(_selected, proposed)
	var hits := _collect(_selected, _world_pts(xf, corners), sides, false)
	if hits.is_empty():
		return {"ok": true, "pos": proposed}
	var pushed := proposed
	var offsets := _edge_offsets(xf, start_xf, hits, drag)
	if not offsets.is_empty():
		pushed = proposed + xf.basis * _combine(offsets)
		xf = _pose(_selected, pushed)
		if _collect(_selected, _world_pts(xf, corners), sides, false).is_empty():
			return {"ok": true, "pos": pushed}
	if pushed.distance_to(start_pos) < 0.001:
		var started := _collect(_selected, _world_pts(start_xf, corners), sides, false).size()
		if hits.size() <= started:
			return {"ok": true, "pos": proposed}
		return {"ok": false, "pos": start_pos}
	var path_hits := _collect(_selected, _path_pts(start_xf, xf, corners), sides, true)
	if not path_hits.is_empty():
		var longest := Vector3.ZERO
		for item in path_hits:
			var row: Dictionary = item
			var shift := _path_shift(xf, row["a"] as Vector3, row["p"] as Vector3)
			if shift.length() > longest.length():
				longest = shift
		if longest.length() > 0.0:
			pushed += xf.basis * longest
			xf = _pose(_selected, pushed)
	var stayed := _collect(_selected, _world_pts(xf, corners), sides, false)
	if stayed.is_empty():
		return {"ok": true, "pos": pushed}
	# The wall solids can already overlap a piece that was placed before they
	# existed. Sliding is allowed while the move does not pick up more contacts.
	var before := _collect(_selected, _world_pts(start_xf, corners), sides, false).size()
	if stayed.size() <= before:
		return {"ok": true, "pos": pushed}
	return {"ok": false, "pos": start_pos}


func _edge_offsets(xf: Transform3D, start_xf: Transform3D, hits: Array, drag: Vector3) -> Array[Vector3]:
	var offsets: Array[Vector3] = []
	for item in hits:
		var row: Dictionary = item
		var shift := _segment_offset(xf, start_xf, row["a"] as Vector3, row["b"] as Vector3, row["p"] as Vector3, row["n"] as Vector3, drag)
		if shift.length() > 0.0001:
			offsets.append(shift)
	return offsets


func _segment_offset(xf: Transform3D, start_xf: Transform3D, a: Vector3, b: Vector3, hit: Vector3, normal: Vector3, drag: Vector3) -> Vector3:
	var inv := xf.affine_inverse()
	var local_normal := inv.basis * normal
	var nlen2 := local_normal.length_squared()
	if nlen2 < 0.0001:
		return Vector3.ZERO
	var start_inv := start_xf.affine_inverse()
	var seen := start_inv * hit
	var seen_normal := start_inv.basis * normal
	if (seen - drag).dot(seen_normal) > 0.0:
		return Vector3.ZERO
	var local_hit := inv * hit
	var along_a := local_normal * (local_hit - inv * a).dot(local_normal) / nlen2
	if along_a.dot(local_normal) > 0.0:
		return along_a * 1.01
	return local_normal * (local_hit - inv * b).dot(local_normal) / nlen2 * 1.01


func _path_shift(xf: Transform3D, a: Vector3, hit: Vector3) -> Vector3:
	var inv := xf.affine_inverse()
	return inv * hit - inv * a


func _combine(offsets: Array[Vector3]) -> Vector3:
	var ortho1 := offsets[0]
	var ortho2 := Vector3.ZERO
	var v1 := ortho1.normalized()
	for i in range(1, offsets.size()):
		var offset := offsets[i]
		if offset.length() < 0.0001:
			continue
		var dp := v1.dot(offset.normalized())
		if absf(dp) > 0.95:
			if offset.length() > ortho1.length():
				ortho1 = offset
		elif absf(dp) < 0.05:
			if offset.length() > ortho2.length():
				ortho2 = offset
		else:
			var span := ortho1.length_squared()
			if span < 0.0001:
				continue
			var parallel := ortho1 * offset.dot(ortho1) / span
			var perp := offset - parallel
			if parallel.length() > ortho1.length():
				ortho1 = parallel
			if perp.length() > ortho2.length():
				ortho2 = perp
	return ortho1 + ortho2


func _collect(piece: Node3D, ends: PackedVector3Array, sides: bool, paths: bool) -> Array:
	var hits: Array = []
	var count := 4 if paths else 6
	for i in count:
		var a := ends[i * 2]
		var b := ends[i * 2 + 1]
		if a.distance_to(b) < 0.001:
			continue
		if sides:
			if not _upstairs():
				_hit_sphere(a, b, _door_center(), _DOOR_RADIUS, hits)
			_hit_sphere(a, b, _UP_HOUSE.UP_ARCH if _upstairs() else _UP_HOUSE.ARCH, _ARCH_RADIUS, hits)
			_hit_sides(piece, a, b, hits)
		_hit_walls(a, b, hits)
	return hits


func _hit_sphere(a: Vector3, b: Vector3, center: Vector3, radius: float, hits: Array) -> void:
	var delta := b - a
	var qa := delta.length_squared()
	if qa < 0.0001:
		return
	var from_center := a - center
	var qb := 2.0 * from_center.dot(delta)
	var qc := from_center.length_squared() - radius * radius
	var disc := qb * qb - 4.0 * qa * qc
	if disc < 0.0:
		return
	var root := sqrt(disc)
	var t1 := (-qb - root) / (2.0 * qa)
	var t2 := (-qb + root) / (2.0 * qa)
	var t := -1.0
	if t1 >= 0.0 and t1 <= 1.0:
		t = t1
	elif t2 >= 0.0 and t2 <= 1.0:
		t = t2
	if t < 0.0:
		return
	var point := a.lerp(b, t)
	var normal := point - center
	if normal.length() < 0.0001:
		return
	hits.append({"a": a, "b": b, "p": point, "n": normal.normalized()})


func _hit_sides(piece: Node3D, a: Vector3, b: Vector3, hits: Array) -> void:
	if _root == null:
		return
	for child in _root.get_children():
		var other := child as Node3D
		if other == null or other == piece:
			continue
		var other_id := _FURNITURE.item_id(String(other.get_meta("token", "")))
		if _FURNITURE.is_painting(other_id) or _FURNITURE.is_rug(other_id):
			continue
		for face in _quads(other):
			var row: Dictionary = face
			var point: Variant = _hit_quad(a, b, row["o"] as Vector3, row["u"] as Vector3, row["v"] as Vector3, row["n"] as Vector3)
			if point == null:
				continue
			hits.append({"a": a, "b": b, "p": point as Vector3, "n": row["n"] as Vector3})


func _hit_quad(a: Vector3, b: Vector3, origin: Vector3, edge_u: Vector3, edge_v: Vector3, normal: Vector3) -> Variant:
	var denom := normal.dot(b - a)
	if absf(denom) < 0.0001:
		return null
	var t := normal.dot(origin - a) / denom
	if t < 0.0 or t > 1.0:
		return null
	var point := a.lerp(b, t)
	var rel := point - origin
	var uu := edge_u.length_squared()
	var vv := edge_v.length_squared()
	if uu < 0.0001 or vv < 0.0001:
		return null
	var u := rel.dot(edge_u) / uu
	var v := rel.dot(edge_v) / vv
	if u < 0.0 or u > 1.0 or v < 0.0 or v > 1.0:
		return null
	return point


func _hit_walls(a: Vector3, b: Vector3, hits: Array) -> void:
	if _selected == null:
		return
	var space := _selected.get_world_3d().direct_space_state
	var from := a
	var dir := b - a
	if dir.length() < 0.001:
		return
	dir = dir.normalized()
	for _step in 4:
		if from.distance_to(b) < 0.02:
			return
		var query := PhysicsRayQueryParameters3D.create(from, b)
		query.collision_mask = 1
		query.collide_with_areas = false
		query.exclude = _rids
		var found := space.intersect_ray(query)
		if found.is_empty():
			return
		var normal: Vector3 = found.normal
		var point: Vector3 = found.position
		if absf(normal.y) < 0.1:
			hits.append({"a": a, "b": b, "p": point, "n": normal})
		from = point + dir * 0.05


func _quads(piece: Node3D) -> Array:
	var box := _local_box(piece)
	var lo := box.position
	var hi := box.end
	lo.x -= 0.09
	lo.z -= 0.09
	hi.x += 0.09
	hi.z += 0.09
	var xf := piece.global_transform
	var faces: Array[Vector3] = [
		lo, Vector3(0.0, 0.0, hi.z - lo.z), Vector3(0.0, hi.y - lo.y, 0.0),
		Vector3(hi.x, lo.y, lo.z), Vector3(0.0, 0.0, hi.z - lo.z), Vector3(0.0, hi.y - lo.y, 0.0),
		lo, Vector3(hi.x - lo.x, 0.0, 0.0), Vector3(0.0, hi.y - lo.y, 0.0),
		Vector3(lo.x, lo.y, hi.z), Vector3(hi.x - lo.x, 0.0, 0.0), Vector3(0.0, hi.y - lo.y, 0.0),
	]
	var center := xf * box.get_center()
	var out: Array = []
	for i in 4:
		var origin := xf * faces[i * 3]
		var edge_u := xf.basis * faces[i * 3 + 1]
		var edge_v := xf.basis * faces[i * 3 + 2]
		var normal := edge_u.cross(edge_v)
		if normal.length() < 0.0001:
			continue
		normal = normal.normalized()
		if normal.dot(origin - center) < 0.0:
			normal = -normal
		out.append({"o": origin, "u": edge_u, "v": edge_v, "n": normal})
	return out


func _foot_corners(piece: Node3D) -> PackedVector3Array:
	var box := _local_box(piece)
	var lo := box.position
	var hi := box.end
	lo.x -= 0.1
	lo.z -= 0.1
	hi.x += 0.1
	hi.z += 0.1
	return PackedVector3Array([
		Vector3(lo.x, 0.2, lo.z),
		Vector3(hi.x, 0.2, lo.z),
		Vector3(hi.x, 0.2, hi.z),
		Vector3(lo.x, 0.2, hi.z),
	])


func _drag_point(piece: Node3D) -> Vector3:
	var box := _local_box(piece)
	var lo := box.position
	var hi := box.end
	lo.x -= 0.1
	lo.z -= 0.1
	hi.x += 0.1
	hi.z += 0.1
	var mid := (lo + hi) * 0.5
	var id := _FURNITURE.item_id(String(piece.get_meta("token", "")))
	if _FURNITURE.is_painting(id):
		return Vector3(mid.x, mid.y, lo.z)
	return Vector3(mid.x, lo.y, mid.z)


func _world_pts(xf: Transform3D, corners: PackedVector3Array) -> PackedVector3Array:
	var world: Array[Vector3] = [
		xf * corners[0], xf * corners[1],
		xf * corners[1], xf * corners[2],
		xf * corners[2], xf * corners[3],
		xf * corners[3], xf * corners[0],
		xf * corners[0], xf * corners[2],
		xf * corners[1], xf * corners[3],
	]
	return PackedVector3Array(world)


func _path_pts(start_xf: Transform3D, xf: Transform3D, corners: PackedVector3Array) -> PackedVector3Array:
	var world: Array[Vector3] = []
	for i in 4:
		world.append(xf * corners[i])
		world.append(start_xf * corners[i])
	return PackedVector3Array(world)


func _pose(piece: Node3D, global_pos: Vector3) -> Transform3D:
	var parent := piece.get_parent() as Node3D
	var local_pos := global_pos
	if parent != null:
		local_pos = parent.global_transform.affine_inverse() * global_pos
	var local := Transform3D(Basis(Vector3.UP, piece.rotation.y).scaled(piece.scale), local_pos)
	if parent == null:
		return local
	return parent.global_transform * local


func _local_box(piece: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var inv := piece.global_transform.affine_inverse()
	for mesh in piece.find_children("*", "MeshInstance3D", true, false):
		if _FURNITURE.is_loose(mesh):
			continue
		var inst := mesh as MeshInstance3D
		var mesh_box := inst.get_aabb()
		var to_piece := inv * inst.global_transform
		for i in 8:
			var corner: Vector3 = to_piece * mesh_box.get_endpoint(i)
			if first:
				box = AABB(corner, Vector3.ZERO)
				first = false
			else:
				box = box.expand(corner)
	if first:
		box = AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 1.0, 1.0))
	return box


func _door_center() -> Vector3:
	var scene := _host.get_parent() as Node3D
	var local := Vector3(_DOOR.x, 0.0, _DOOR.y)
	if scene == null:
		return local
	return scene.to_global(local)


func _reach(node: Node3D) -> float:
	var wide := 0.8
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		var box := (mesh as MeshInstance3D).get_aabb().size
		var scale := (mesh as MeshInstance3D).global_basis.get_scale()
		wide = maxf(wide, maxf(absf(box.x * scale.x), absf(box.z * scale.z)))
	return wide * 0.45


func _table_at(point: Vector3) -> Node3D:
	var best: Node3D = null
	var best_top := -1.0e9
	for child in _root.get_children():
		var piece := child as Node3D
		if piece == null or piece == _selected or not piece.visible:
			continue
		if not _FURNITURE.is_table(_FURNITURE.item_id(String(piece.get_meta("token", "")))):
			continue
		var box := _world_box(piece)
		if point.x < box.position.x or point.x > box.end.x:
			continue
		if point.z < box.position.z or point.z > box.end.z:
			continue
		var top := box.position.y + box.size.y
		if top > best_top:
			best = piece
			best_top = top
	return best


func _top(table: Node3D) -> float:
	return _world_box(table).end.y


func _world_box(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var meshes: Array[MeshInstance3D] = []
	if node is MeshInstance3D:
		meshes.append(node as MeshInstance3D)
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		if not _FURNITURE.is_loose(mesh):
			meshes.append(mesh as MeshInstance3D)
	for inst in meshes:
		var world := inst.global_transform * inst.get_aabb()
		if first:
			box = world
			first = false
		else:
			box = box.merge(world)
	if first:
		box = AABB(node.global_position, Vector3.ONE)
	return box


func _piece_at(hit: Dictionary) -> Node3D:
	if hit.is_empty() or _root == null:
		return null
	var point: Vector3 = hit.position
	var best: Node3D = null
	var best_gap := 4.0
	for child in _root.get_children():
		var piece := child as Node3D
		if piece == null or not piece.visible:
			continue
		var gap := Vector2(piece.global_position.x - point.x, piece.global_position.z - point.z).length()
		if gap < best_gap and gap <= _reach(piece) + 0.4:
			best = piece
			best_gap = gap
	return best


## pickGeom. The piece under the pointer, not the first wall the ray meets.
func _pick_piece(screen: Vector2) -> Node3D:
	if _root == null:
		return null
	var camera := _view()
	if camera == null:
		return null
	var origin := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var best: Node3D = null
	var best_t := 200.0
	for child in _root.get_children():
		var piece := child as Node3D
		if piece == null or not piece.visible:
			continue
		var along: Variant = _ray_aabb(origin, dir, _world_box(piece).grow(0.3))
		if along == null:
			continue
		var t := float(along)
		if t < best_t:
			best_t = t
			best = piece
	if best != null:
		return best
	var dropped: Variant = _floor_point(origin, dir)
	if dropped == null:
		return null
	return _piece_at({"position": dropped})


func _ray_aabb(origin: Vector3, dir: Vector3, box: AABB) -> Variant:
	var tmin := 0.0
	var tmax := 200.0
	var bmin := box.position
	var bmax := box.end
	var origin_axis: Array[float] = [origin.x, origin.y, origin.z]
	var dir_axis: Array[float] = [dir.x, dir.y, dir.z]
	var min_axis: Array[float] = [bmin.x, bmin.y, bmin.z]
	var max_axis: Array[float] = [bmax.x, bmax.y, bmax.z]
	for axis in 3:
		var o := origin_axis[axis]
		var d := dir_axis[axis]
		var mn := min_axis[axis]
		var mx := max_axis[axis]
		if absf(d) < 0.0000001:
			if o < mn or o > mx:
				return null
			continue
		var t1 := (mn - o) / d
		var t2 := (mx - o) / d
		if t1 > t2:
			var swap := t1
			t1 = t2
			t2 = swap
		tmin = maxf(tmin, t1)
		tmax = minf(tmax, t2)
		if tmin > tmax:
			return null
	if tmax < 0.0:
		return null
	return tmin


## FurnitureDragBitmask lands on the floor. The wall trimesh is closer to an
## overhead ray than the floor is, so the drag uses the floor plane itself.
func _floor_point(origin: Vector3, dir: Vector3) -> Variant:
	if absf(dir.y) < 0.00001:
		return null
	var floor_y := _floor_y()
	var t := (floor_y - origin.y) / dir.y
	if t < 0.0 or t > 250.0:
		return null
	return origin + dir * t


func _wall_ray(origin: Vector3, dir: Vector3) -> Dictionary:
	if _root == null:
		return {}
	var space := _root.get_world_3d().direct_space_state
	if space == null:
		return {}
	var skip: Array[RID] = _rids.duplicate()
	var end := origin + dir * 200.0
	for _step in 8:
		var query := PhysicsRayQueryParameters3D.create(origin, end)
		query.collision_mask = 1
		query.collide_with_areas = false
		query.exclude = skip
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return {}
		var normal: Vector3 = hit.normal
		if absf(normal.y) <= 0.45 and (hit["collider"] as Node).name != &"FurnitureGate":
			return hit
		skip.append(hit.rid as RID)
	return {}


func _select(piece: Node3D) -> void:
	if _selected != null and is_instance_valid(_selected):
		_mark(_selected, false)
	_selected = piece
	_held = ""
	if _selected != null:
		_mark(_selected, true)
	_show_held()


func _mark(piece: Node3D, on: bool) -> void:
	var overlay: Material = _glow() if on else null
	if piece is MeshInstance3D:
		(piece as MeshInstance3D).material_overlay = overlay
	for mesh in piece.find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).material_overlay = overlay


func _glow() -> StandardMaterial3D:
	var flat := StandardMaterial3D.new()
	flat.albedo_color = Color(1.0, 0.85, 0.3, 0.45)
	flat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return flat


func _save(piece: Node3D) -> void:
	var token := String(piece.get_meta("token", ""))
	if token == "":
		return
	_LAYOUT.remember(token, piece.position, rad_to_deg(piece.rotation.y), rad_to_deg(piece.rotation.z))


func _room_tokens() -> PackedStringArray:
	var tokens := PackedStringArray()
	if _root == null:
		return tokens
	for child in _root.get_children():
		if child.has_meta("token"):
			tokens.append(String(child.get_meta("token")))
	for token in _LAYOUT.windows():
		if not token.is_empty() and not tokens.has(token):
			tokens.append(token)
	return tokens


func _piece(token: String) -> Node3D:
	if _root == null:
		return null
	return _root.get_node_or_null(token.replace(":", "_")) as Node3D


func _wall_yaw(normal: Vector3) -> float:
	# A painting has one side, and it looks along its own +Z, out from the wall.
	return atan2(normal.x, normal.z)


func _over_gui() -> bool:
	var hovered := get_viewport().gui_get_hovered_control()
	return hovered != null and _layer.is_ancestor_of(hovered)


func _label(token: String) -> String:
	var bits := token.split(":")
	if bits.size() >= 2 and bits[1] == "own":
		return "House's Own"
	var key := bits[0] + ":" + _FURNITURE.item_id(token) if bits.size() >= 2 else token
	var named := _FURNITURE.starter_name(_FURNITURE.item_id(token))
	if named == "":
		named = String(_names.get(key, ""))
	if named == "" and bits[0] == "furniture":
		named = _FURNITURE.shop_name(_FURNITURE.item_id(token))
	if named == "":
		named = bits[0].capitalize() if bits.size() >= 2 else "Furniture"
	return named


func _load_names() -> void:
	for item: Dictionary in [_SLOT_ODDS.for_sale()] + _CASINO.furniture():
		_names["furniture:%d" % int(item["id"])] = String(item["name"])
	if not FileAccess.file_exists(_ISSUE):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ISSUE))
	if not (parsed is Dictionary):
		return
	for week in (parsed as Dictionary).get("weeks", []):
		if not (week is Array):
			continue
		for item in week:
			if item is Dictionary:
				var kind := String(item.get("kind", ""))
				if kind == "furniture" or kind == "window" or kind in _PAPER:
					_names["%s:%d" % [kind, int(item.get("id", -1))]] = String(item.get("name", ""))


func _measure(scene: Node3D) -> AABB:
	var box := AABB()
	var started := false
	var geom := scene.get_node_or_null("Geometry")
	if geom == null:
		return AABB(Vector3(-8, 0, -8), Vector3(16, 4, 16))
	for mesh in geom.find_children("*", "MeshInstance3D", true, false):
		var shape := mesh as MeshInstance3D
		# Only the walls and the floor are the room. A window brings a whole
		# view with it, and that reaches far outside and under the floor.
		if shape.mesh == null or not (String(shape.name).begins_with("wall_") or String(shape.name).begins_with("floor")):
			continue
		var local := shape.get_aabb()
		var world := shape.global_transform * local
		if not started:
			box = world
			started = true
		else:
			box = box.merge(world)
	if not started:
		return AABB(Vector3(-8, 0, -8), Vector3(16, 4, 16))
	return box


func _view() -> Camera3D:
	if _host == null:
		return null
	var scene := _host.get_parent()
	if scene == null:
		return null
	return scene.get_node_or_null("ToonCamera") as Camera3D


func _dock() -> void:
	if _move == null:
		return
	var view := get_viewport().get_visible_rect().size
	if view.y < 2.0:
		return
	# A squarer window still has to fit the panel and the row of buttons beside it.
	_k = minf(_LOOK.step(view, 720.0), view.x / 1030.0)
	var wide := view.x / _k
	var tall := view.y / _k
	# Under the friends button, clear of the chat, the laff meter and the book.
	_move.call("seat", wide - 124.0, 92.0, 112.0, 38.0, _k)
	_panel.call("fit", _k)
	_done.call("seat", wide - 134.0, 14.0, 120.0, 46.0, _k)
	_done.set("letters", 22.0)
	var middle := (_PANEL.WIDE + 14.0 + wide) * 0.5
	_lay(_view_bar, middle, tall - 14.0, 102.0, 0.0)
	_lay(_held_bar, middle, tall - 74.0, 116.0, 26.0)
	_ask.position = Vector2(middle - 190.0, tall * 0.5 - 80.0) * _k
	_ask.size = Vector2(380.0, 144.0) * _k
	var pair := _ask_buttons[1].visible
	_ask_buttons[0].call("seat", 52.0 if pair else 125.0, 88.0, 130.0, 40.0, _k)
	_ask_buttons[1].call("seat", 198.0, 88.0, 130.0, 40.0, _k)
	for bar: Control in [_view_bar, _held_bar, _ask]:
		bar.queue_redraw()


## Sets a row of buttons in the middle of what the panel leaves free.
func _lay(bar: Control, middle: float, foot: float, each: float, head: float) -> void:
	var count := bar.get_child_count()
	var wide := count * (each + 6.0) + 10.0
	bar.size = Vector2(wide, 50.0 + head) * _k
	bar.position = Vector2(middle - wide * 0.5, foot - 50.0 - head) * _k
	for index in count:
		bar.get_child(index).call("seat", 8.0 + index * (each + 6.0), 6.0 + head, each, 37.0, _k)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_SIZE_CHANGED:
		_dock()


func _hud() -> Node:
	if _host != null and _host.has_method("_hud"):
		return _host.call("_hud")
	return self
