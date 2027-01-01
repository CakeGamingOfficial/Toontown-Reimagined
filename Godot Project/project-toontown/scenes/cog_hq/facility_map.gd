extends Control

## The map inside a Cog facility. It works like the street map: the corner button and
## the same key open it, and the arrow is the Toon. The rooms are different every trip,
## so facility_plan.gd traces the ones that are really here and this draws them. Each one
## is photographed from above, so what is inside it shows as well. A room gets its color
## once the Toon has been in it.

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _PLAN := preload("res://scenes/cog_hq/facility_plan.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const _MINT := preload("res://scenes/cog_hq/mint_elevator.gd")
const _OFFICE := preload("res://scenes/cog_hq/office_run.gd")
const _COURSE := preload("res://scenes/cog_hq/course_run.gd")
const _DIR := "res://assets/gui/questmap/"

## What each kind of Cog's place looks like from above.
const _LOOKS := {
	"s": {"icon": preload("res://assets/gui/cogs/SalesIcon.png"), "floor": Color(0.93, 0.68, 0.52), "wall": Color(0.45, 0.17, 0.2), "tint": Color(0.86, 0.3, 0.3)},
	"m": {"icon": preload("res://assets/gui/cogs/MoneyIcon.png"), "floor": Color(0.66, 0.86, 0.62), "wall": Color(0.12, 0.36, 0.27), "tint": Color(0.2, 0.66, 0.42)},
	"l": {"icon": preload("res://assets/gui/cogs/LegalIcon.png"), "floor": Color(0.68, 0.77, 0.95), "wall": Color(0.19, 0.24, 0.48), "tint": Color(0.3, 0.45, 0.86)},
	"c": {"icon": preload("res://assets/gui/cogs/CorpIcon.png"), "floor": Color(0.62, 0.85, 0.42), "wall": Color(0.4, 0.25, 0.14), "tint": Color(0.6, 0.42, 0.24)},
	"p": {"icon": preload("res://assets/gui/cogs/ProtoIcon.png"), "floor": Color(1.0, 0.79, 0.44), "wall": Color(0.48, 0.24, 0.1), "tint": Color(0.95, 0.55, 0.15)},
}
const _MINTS := {12500: "Coin Mint", 12600: "Dollar Mint", 12700: "Bullion Mint"}
## The colors of a room nobody has been in yet lean this far toward _DIM.
const _UNSEEN := 0.62
const _DIM := Color(0.36, 0.37, 0.47)
## How much of the card the rooms get. The name card sits under them.
const _ROOMS_TALL := 0.83
## The longest side of a room's photograph, and how many dots it has for a unit of ground.
const _PHOTO_MOST := 640.0
const _PHOTO_DOTS := 4.0
## How strongly a photograph shows over the plain floor, in a room the Toon has seen and in one they haven't.
const _PHOTO_SEEN := 0.8
const _PHOTO_UNSEEN := 0.3
## How much ground one tile of the floor pattern covers.
const _TILE := 24.0

## The rooms, as facility_plan.gd found them, with their outlines.
var _rooms: Array[Dictionary] = []
var _others: Array[Node3D] = []
## The next room to trace, and the one a helper thread is working on.
var _next := 0
var _job := -1
var _traced: Dictionary = {}
var _camera: Camera3D
var _studio: SubViewport
var _stage: Node3D
var _frames := 0
var _ready_to_draw := false
var _look: Dictionary = {}
var _file := ""

var _open := false
var _held := false
var _where := Vector3.ZERO
var _heading := 0.0
var _time := 0.0
var _wait := 0.0
var _room := -1

var _area := Rect2()
## Pixels for one unit of ground, across and down.
var _scale := Vector2.ONE
var _middle := Vector2.ZERO

var _open_button: TextureButton
var _close_button: TextureButton
var _panel: Control
var _floors: Control
var _over: Control
var _arrow: TextureRect
var _tiles: Texture2D


## The kind of map this scene needs, or nothing at all.
static func fits(scene_path: String) -> bool:
	return _PLAN.owner_of(scene_path.get_file()) != ""


func setup(scene_path: String) -> bool:
	_file = scene_path.get_file()
	_look = _LOOKS.get(_PLAN.owner_of(_file), {})
	if _look.is_empty():
		return false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 12
	_tiles = _pattern()
	_panel = Control.new()
	_panel.name = "FacilityMap"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	add_child(_panel)
	_floors = _sheet(_draw_rooms)
	_floors.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_over = _sheet(_draw_over)
	_arrow = TextureRect.new()
	_arrow.texture = load(_DIR + "tt_t_gui_qst_arrow.png") as Texture2D
	_arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_arrow)
	_open_button = _button("tt_t_gui_qst_mapClose.png", "tt_t_gui_qst_mapTryToOpen.png", show_map)
	_close_button = _button("tt_t_gui_qst_mapOpen.png", "tt_t_gui_qst_mapTryToClose.png", hide_map)
	_close_button.visible = false
	get_viewport().size_changed.connect(_layout)
	_layout()
	return true


func _exit_tree() -> void:
	if _job >= 0:
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1


func _sheet(painter: Callable) -> Control:
	var sheet := Control.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sheet.draw.connect(painter)
	_panel.add_child(sheet)
	return sheet


func _button(normal: String, hover: String, action: Callable) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = load(_DIR + normal) as Texture2D
	button.texture_pressed = button.texture_normal
	button.texture_hover = load(_DIR + hover) as Texture2D
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.z_index = 1
	button.pressed.connect(action)
	_GUI.button_sounds(button)
	add_child(button)
	return button


# The same calls the street map answers


func follow(where: Vector3, heading: float) -> void:
	_where = where
	_heading = heading


## The corner map button stays off during a fight.
func set_corner_button(shown: bool) -> void:
	_held = not shown
	if _held:
		hide_map()
	_open_button.visible = shown and not _open


func toggle() -> void:
	if _open:
		hide_map()
	elif not _held:
		show_map()


func show_map() -> void:
	_open = true
	_panel.visible = true
	_open_button.visible = false
	_close_button.visible = true
	_look_around()
	_layout()


func hide_map() -> void:
	_open = false
	_panel.visible = false
	_close_button.visible = false
	_open_button.visible = not _held


## The corner button, so the names at the edge of the screen keep off it.
func screen_rect() -> Rect2:
	return _open_button.get_global_rect() if is_visible_in_tree() else Rect2()


func _process(delta: float) -> void:
	_time += delta
	_wait -= delta
	if not _ready_to_draw:
		_trace_next()
		return
	if _wait <= 0.0:
		_wait = 0.25
		_look_around()
	if _open:
		_place_arrow()
		_over.queue_redraw()


# Finding out what is here


## One room each frame, and the slow half of it on another thread, so nothing stutters.
func _trace_next() -> void:
	if _job >= 0:
		if not WorkerThreadPool.is_task_completed(_job):
			return
		WorkerThreadPool.wait_for_task_completion(_job)
		_job = -1
		_rooms[_next].merge(_traced)
		_pose()
		return
	if _stage != null:
		# It takes a frame or two before the picture is really there.
		_frames += 1
		if _frames < 3:
			return
		_rooms[_next]["photo"] = _develop()
		_stage.queue_free()
		_stage = null
		_next += 1
	if _rooms.is_empty():
		# The Protobots' rooms only come once the server has said which.
		if _wait > 0.0:
			return
		_wait = 0.5
		_rooms = _PLAN.rooms(get_tree().current_scene)
		for room: Dictionary in _rooms:
			_others.append_array(room["nodes"] as Array[Node3D])
		return
	if _next < _rooms.size():
		var corners := _PLAN.corners(_rooms[_next], _others)
		_job = WorkerThreadPool.add_task(func() -> void: _traced = _PLAN.trace(corners))
		return
	_finish()


## Stands a copy of the room in a little world of its own, with a camera over it.
func _pose() -> void:
	var box: Rect2 = _rooms[_next]["box"]
	if (_rooms[_next]["lines"] as Array).is_empty():
		_next += 1
		return
	if _studio == null:
		_studio = SubViewport.new()
		_studio.own_world_3d = true
		_studio.transparent_bg = true
		_studio.msaa_3d = Viewport.MSAA_4X
		add_child(_studio)
		_camera = Camera3D.new()
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		_camera.rotation.x = -PI * 0.5
		var air := Environment.new()
		air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		air.ambient_light_color = Color.WHITE
		_camera.environment = air
		_studio.add_child(_camera)
		_camera.make_current()
	var dots := minf(_PHOTO_DOTS, _PHOTO_MOST / maxf(box.size.x, box.size.y))
	_studio.size = Vector2i((box.size * dots).ceil())
	var heights: Vector2 = _rooms[_next]["heights"]
	_camera.size = box.size.y
	_camera.near = 0.05
	_camera.far = heights.y - heights.x + 60.0
	# A roof is one foot thick, and the camera has to be under it.
	var high := heights.y + (-1.6 if _PLAN.roofed(_rooms[_next]) else 20.0)
	_camera.position = Vector3(box.get_center().x, high, box.get_center().y)
	_stage = _PLAN.copy(_rooms[_next], _others)
	_studio.add_child(_stage)
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	_frames = 0


## Cog places are dark, so each photograph is brightened until the map can be read.
func _develop() -> Texture2D:
	var picture := _studio.get_texture().get_image()
	if picture == null or picture.is_empty():
		return null
	var speck := picture.duplicate() as Image
	speck.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	var light := speck.get_pixel(0, 0)
	var whole := maxf(light.get_luminance() / maxf(light.a, 0.05), 0.05)
	picture.adjust_bcs(clampf(0.5 / whole, 0.8, 3.5), 1.1, 1.35)
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)


func _finish() -> void:
	_others.clear()
	if _studio != null:
		_studio.queue_free()
		_studio = null
	var number := 0
	var first := true
	for room: Dictionary in _rooms:
		room.erase("nodes")
		room["cogs"] = 0
		room["seen"] = false
		if String(room["kind"]) != "hall":
			number += 1
		room["number"] = number
		if (room["lines"] as Array).is_empty():
			continue
		_area = room["box"] if first else _area.merge(room["box"])
		first = false
	_ready_to_draw = true
	_look_around()
	_layout()


## Which room the Toon is in, and where there are still Cogs.
func _look_around() -> void:
	if not _ready_to_draw:
		return
	var changed := false
	var stood := _room_at(_where, _room)
	if stood >= 0 and stood != _room:
		_room = stood
		_rooms[stood]["seen"] = true
		changed = true
	var counts: Dictionary[int, int] = {}
	var keeper := get_tree().current_scene.get_node_or_null("StreetSuits") if get_tree().current_scene != null else null
	var spawned: Variant = keeper.get("_spawned") if keeper != null else null
	if spawned is Dictionary:
		for entry: Variant in (spawned as Dictionary).values():
			if not is_instance_valid(entry):
				continue
			# A Factory keeps each Cog together with the path it walks.
			var cog: Variant = (entry as Object).get("actor") if not (entry is Node3D) else entry
			if is_instance_valid(cog) and cog is Node3D and (cog as Node3D).is_inside_tree():
				var at := _room_at((cog as Node3D).global_position, -1)
				if at >= 0:
					counts[at] = counts.get(at, 0) + 1
	for index: int in _rooms.size():
		var count: int = counts.get(index, 0)
		changed = changed or (count > 0) != (int(_rooms[index]["cogs"]) > 0)
		_rooms[index]["cogs"] = count
	if changed:
		_floors.queue_redraw()


## Rooms can pass over each other, so the height counts too. A Toon in a doorway stays
## in the room they were in.
func _room_at(at: Vector3, before: int) -> int:
	var spot := Vector2(at.x, at.z)
	var best := -1
	var nearest := INF
	for index: int in _rooms.size():
		if not (_rooms[index]["box"] as Rect2).has_point(spot):
			continue
		var heights: Vector2 = _rooms[index]["heights"]
		var off := absf(at.y - clampf(at.y, heights.x - 2.0, heights.y + 2.0)) + (0.0 if index == before else 0.01)
		if off >= nearest:
			continue
		for line: PackedVector2Array in _rooms[index]["lines"]:
			if Geometry2D.is_point_in_polygon(spot, line):
				nearest = off
				best = index
				break
	return best


# Drawing


func _layout() -> void:
	if _panel == null:
		return
	var view := get_viewport().get_visible_rect().size
	_GUI.place(_panel, view, 0.0, 0.08, 1.5, 1.6)
	# The rolled map sits just above the shticker book, right edges lined up.
	var book := ShtickerBook.closed_rect(view)
	var side := book.size.x * 0.205 / 0.305
	var at := Vector2(book.end.x - side, book.position.y - side - 6.0)
	if at.y < 0.0:
		at.y = book.end.y + 6.0
	at = preload("res://scenes/shticker/ui_settings.gd").moved("map", at, Vector2(side, side), view)
	for button: TextureButton in [_open_button, _close_button]:
		button.position = at
		button.size = Vector2(side, side)
	if not _ready_to_draw or _area.size.x < 1.0:
		return
	var room := Vector2(_panel.size.x, _panel.size.y * _ROOMS_TALL)
	var edge := _panel.size.y * 0.03
	var fit := minf((room.x - edge * 2.0) / _area.size.x, (room.y - edge * 2.0) / _area.size.y)
	_scale = Vector2(fit, fit)
	# The Protobots' buildings are one long row, so it is drawn wider than it really is.
	var least := room.y * 0.17
	if _area.size.x * fit < least:
		_scale.x = minf(least / _area.size.x, fit * 2.0)
	elif _area.size.y * fit < least:
		_scale.y = minf(least / _area.size.y, fit * 2.0)
	_middle = room * 0.5 - _area.get_center() * _scale
	for index: int in _rooms.size():
		_shape_room(_rooms[index])
	_place_arrow()
	_floors.queue_redraw()
	_over.queue_redraw()


## A room's outline at this size, and the thicker one its walls stand on.
func _shape_room(room: Dictionary) -> void:
	var shapes: Array[PackedVector2Array] = []
	var walls: Array[PackedVector2Array] = []
	var thick := maxf(_panel.size.y * 0.0065, 2.0)
	for line: PackedVector2Array in room["lines"]:
		var shape := PackedVector2Array()
		for spot: Vector2 in line:
			shape.append(_on_map(spot))
		if Geometry2D.triangulate_polygon(shape).is_empty():
			continue
		# Growing a shape only works when its corners run the right way around.
		if Geometry2D.is_polygon_clockwise(shape):
			shape.reverse()
		shapes.append(shape)
		for wall: PackedVector2Array in Geometry2D.offset_polygon(shape, thick, Geometry2D.JOIN_ROUND):
			if not Geometry2D.is_polygon_clockwise(wall) and not Geometry2D.triangulate_polygon(wall).is_empty():
				walls.append(wall)
	room["shapes"] = shapes
	room["walls"] = walls


func _on_map(spot: Vector2) -> Vector2:
	return spot * _scale + _middle


func _draw_rooms() -> void:
	if not _ready_to_draw:
		_ART.write(_floors, "Drawing the map...", _panel.size * 0.5, int(_panel.size.y * 0.05), _panel.size.x, Color.WHITE, _ART.INK, int(_panel.size.y * 0.012))
		return
	var tall := _panel.size.y
	var deep := maxi(int(tall * 0.012), 3)
	var wall: Color = _look["wall"]
	# A soft shadow first, then the walls, and the floors last, so doorways stay open.
	for step: int in 4:
		var shade := Color(0.0, 0.0, 0.0, 0.13)
		_paint("walls", Vector2(0.0, deep + tall * 0.004 * step), shade, tall * 0.008 * (4 - step))
	for step: int in range(deep, 0, -1):
		_paint("walls", Vector2(0.0, step), wall.darkened(0.45), 0.0)
	for room: Dictionary in _rooms:
		for shape: PackedVector2Array in room["walls"]:
			_floors.draw_colored_polygon(shape, _shown(wall.lightened(0.12), room))
	for room: Dictionary in _rooms:
		var tone := _shown((_look["floor"] as Color).lerp(Color.WHITE, 0.3 if String(room["kind"]) == "hall" else 0.0), room)
		var lines: Array[PackedVector2Array] = room["shapes"]
		for shape: PackedVector2Array in lines:
			var spots := PackedVector2Array()
			for corner: Vector2 in shape:
				spots.append((corner - _middle) / _scale / _TILE)
			_floors.draw_polygon(shape, PackedColorArray([tone]), spots, _tiles)
			var photo := room.get("photo") as Texture2D
			if photo == null:
				continue
			var box: Rect2 = room["box"]
			var pins := PackedVector2Array()
			for corner: Vector2 in shape:
				pins.append(((corner - _middle) / _scale - box.position) / box.size)
			var shown := Color(1.0, 1.0, 1.0, _PHOTO_SEEN) if bool(room["seen"]) else Color(0.62, 0.62, 0.72, _PHOTO_UNSEEN)
			_floors.draw_polygon(shape, PackedColorArray([shown]), pins, photo)
	# A thin line where one room ends and the next one starts.
	var line := wall
	for room: Dictionary in _rooms:
		for shape: PackedVector2Array in room["shapes"]:
			var closed := shape.duplicate()
			closed.append(shape[0])
			_floors.draw_polyline(closed, Color(line, 0.55), maxf(tall * 0.0022, 1.0), true)
	for room: Dictionary in _rooms:
		_draw_mark(room)
	_draw_card()


## Every room at once, in one color.
func _paint(which: String, by: Vector2, tone: Color, grow_px: float) -> void:
	_floors.draw_set_transform(by)
	for room: Dictionary in _rooms:
		for shape: PackedVector2Array in room[which]:
			_floors.draw_colored_polygon(shape, tone)
			if grow_px > 0.0:
				var closed := shape.duplicate()
				closed.append(shape[0])
				_floors.draw_polyline(closed, tone, grow_px)
	_floors.draw_set_transform(Vector2.ZERO)


func _shown(tone: Color, room: Dictionary) -> Color:
	return tone if bool(room["seen"]) else tone.lerp(_DIM, _UNSEEN)


## A green door on the way in, and a Cog badge wherever there are still Cogs.
func _draw_mark(room: Dictionary) -> void:
	var kind := String(room["kind"])
	var box: Rect2 = room["box"]
	var hub := _on_map(_heart(room))
	var least := _panel.size.y * 0.014
	var fit := minf(box.size.x * _scale.x, box.size.y * _scale.y) * 0.3
	if kind == "start":
		var by := clampf(fit, least, _panel.size.y * 0.026)
		_ART.medal(_floors, hub, by, Color(0.2, 0.72, 0.3), null, 0.0)
		_ART.blob(_floors, Rect2(hub + Vector2(-0.34, -0.5) * by, Vector2(0.68, 1.0) * by), by * 0.14, Color.WHITE, Color(0.88, 0.95, 0.88))
		_floors.draw_circle(hub + Vector2(0.18, 0.05) * by, by * 0.09, Color(0.2, 0.5, 0.25), true, -1.0, true)
	elif kind == "end" and _goes_on():
		var by := clampf(fit, least, _panel.size.y * 0.03)
		_ART.medal(_floors, hub, by, Color(0.25, 0.55, 0.95), null, 0.0)
		_floors.draw_colored_polygon(PackedVector2Array([hub + Vector2(0.0, -0.52) * by, hub + Vector2(0.5, 0.05) * by, hub + Vector2(-0.5, 0.05) * by]), Color.WHITE)
		_ART.blob(_floors, Rect2(hub + Vector2(-0.19, 0.0) * by, Vector2(0.38, 0.46) * by), by * 0.05, Color.WHITE, Color.WHITE)
	elif int(room["cogs"]) > 0:
		var by := clampf(fit, least, _panel.size.y * (0.045 if kind == "end" else 0.026))
		var side := by * 2.0
		_floors.draw_circle(hub + Vector2(0.0, by * 0.12), by * 1.05, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
		_floors.draw_texture_rect(_look["icon"] as Texture2D, Rect2(hub - Vector2.ONE * by, Vector2.ONE * side), false)


## The middle of a room, or the nearest thing to it that is really inside the room.
func _heart(room: Dictionary) -> Vector2:
	if room.has("heart"):
		return room["heart"]
	var box: Rect2 = room["box"]
	var best := box.get_center()
	var most := -INF
	for line: PackedVector2Array in room["lines"]:
		for across: int in range(1, 12):
			for down: int in range(1, 12):
				var spot := box.position + box.size * Vector2(across, down) / 12.0
				if not Geometry2D.is_point_in_polygon(spot, line):
					continue
				var away := INF
				for index: int in line.size():
					away = minf(away, spot.distance_to(Geometry2D.get_closest_point_to_segment(spot, line[index], line[(index + 1) % line.size()])))
				away -= spot.distance_to(box.get_center()) * 0.35
				if away > most:
					most = away
					best = spot
	room["heart"] = best
	return best


## True when the last room leads up to another floor and not to a boss.
func _goes_on() -> bool:
	return (_file == _PLAN.OFFICE and _OFFICE.has_next()) or (_file == _PLAN.COURSE and _COURSE.has_next())


## Where this is, and the room the Toon is in.
func _draw_card() -> void:
	var view := _panel.size
	var tint: Color = _look["tint"]
	var card := Rect2(view.x * 0.2, view.y * 0.865, view.x * 0.6, view.y * 0.115)
	_ART.card(_floors, card, card.size.y * 0.24, tint, card.size.y * 0.055)
	var by := card.size.y * 0.52
	var hub := Vector2(card.position.x + by * 0.5, card.get_center().y)
	_ART.medal(_floors, hub, by, tint, null)
	_floors.draw_texture_rect(_look["icon"] as Texture2D, Rect2(hub - Vector2.ONE * by * 0.72, Vector2.ONE * by * 1.44), false)
	var from := hub.x + by * 1.25
	var room := card.end.x - from - card.size.y * 0.2
	var center := from + room * 0.5
	var band := Rect2(from - card.size.y * 0.1, card.position.y + card.size.y * 0.13, room + card.size.y * 0.16, card.size.y * 0.42)
	_ART.blob(_floors, band, band.size.y * 0.4, tint.lightened(0.2), tint.darkened(0.12))
	_ART.write(_floors, _place(), Vector2(center, card.position.y + card.size.y * 0.34), int(card.size.y * 0.34), room, Color.WHITE, _ART.INK, maxi(int(card.size.y * 0.1), 3))
	_ART.write(_floors, _stood(), Vector2(center, card.position.y + card.size.y * 0.74), int(card.size.y * 0.27), room, _ART.INK)


func _place() -> String:
	if _file == _PLAN.MINT:
		return "%s, Floor %d" % [_MINTS.get(_MINT.mint_id, "Cashbot Mint"), _MINT.floor_num + 1]
	var scene := get_tree().current_scene
	var called := String(_TITLES.caption(scene.scene_file_path).get("text", "")).get_slice("\n", 1) if scene != null else ""
	if _file == _PLAN.OFFICE:
		called += ", Floor %d" % (_OFFICE.floor + 1)
	elif _file == _PLAN.COURSE and (_COURSE.floor > 0 or _COURSE.has_next()):
		called += ", Stop %d" % (_COURSE.floor + 1)
	return called


func _stood() -> String:
	if _room < 0:
		return ""
	var room := _rooms[_room]
	var title := String(room["title"]).get_slice(",", 0)
	if String(room["kind"]) == "hall":
		return title
	var count := "Room %d of %d" % [int(room["number"]), int(_rooms[-1]["number"])]
	return count if title == "" else "%s  -  %s" % [title, count]


func _place_arrow() -> void:
	var side := _panel.size.y * 0.05
	_arrow.visible = _ready_to_draw
	_arrow.size = Vector2(side, side)
	_arrow.pivot_offset = _arrow.size * 0.5
	_arrow.position = _on_map(Vector2(_where.x, _where.z)) - _arrow.size * 0.5
	# The arrow picture points right. Heading 0 faces north, which is up on the map.
	_arrow.rotation = deg_to_rad(-90.0 - _heading)


## The room the Toon is in glows, and the mouse brings up a room's name.
func _draw_over() -> void:
	if not _ready_to_draw or _room < 0:
		return
	var beat := 0.5 + 0.5 * sin(_time * 4.0)
	for shape: PackedVector2Array in _rooms[_room]["shapes"]:
		var closed := shape.duplicate()
		closed.append(shape[0])
		_over.draw_polyline(closed, Color(1.0, 0.95, 0.45, 0.45 + 0.5 * beat), _panel.size.y * 0.006, true)
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	var mouse := _over.get_local_mouse_position()
	for index: int in _rooms.size():
		var title := String(_rooms[index]["title"]).get_slice(",", 0)
		if title == "" or String(_rooms[index]["kind"]) == "hall":
			continue
		for shape: PackedVector2Array in _rooms[index]["shapes"]:
			if Geometry2D.is_point_in_polygon(mouse, shape):
				_draw_name(title, mouse)
				return


func _draw_name(title: String, at: Vector2) -> void:
	var px := maxi(int(_panel.size.y * 0.032), 12)
	var wide := _GUI.font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px * 1.2
	var box := Rect2(at.x - wide * 0.5, at.y - px * 2.2, wide, px * 1.6)
	_ART.card(_over, box, px * 0.5, _look["tint"] as Color, px * 0.14)
	_ART.write(_over, title, box.get_center(), px, wide, _ART.INK)


## One floor tile: light plates with a seam, or stripes of mown grass on a Golf Course.
func _pattern() -> Texture2D:
	var side := 64
	var picture := Image.create(side, side, false, Image.FORMAT_RGBA8)
	for y: int in side:
		for x: int in side:
			var light := 1.0
			if _file == _PLAN.COURSE:
				light = 1.0 if posmod(x + y, side) < side / 2.0 else 0.93
			else:
				light = 1.0 if (x < side / 2.0) == (y < side / 2.0) else 0.95
				if x % 32 < 2 or y % 32 < 2:
					light = 0.86
			picture.set_pixel(x, y, Color(light, light, light))
	picture.generate_mipmaps()
	return ImageTexture.create_from_image(picture)
