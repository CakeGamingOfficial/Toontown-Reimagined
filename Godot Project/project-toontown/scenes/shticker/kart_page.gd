extends "res://scenes/shticker/book_sheet.gd"

## KartPage. Customize shows the toon's kart on a turntable, and a click on a part the
## toon owns puts it on. A kart and its parts are bought from a clerk in the Kart Shop.
## Records are the toon's best time on each track, and Trophies are the 33 racing prizes.

const _SharpView := preload("res://scenes/gui/sharp_view.gd")
const _GARAGE := preload("res://scenes/racing/kart_garage.gd")
const _MODEL := preload("res://scenes/racing/kart_model.gd")
const _RULES := preload("res://scenes/racing/kart_rules.gd")
const _TROPHY := preload("res://scenes/racing/race_trophy.gd")
const _DIR := "res://assets/gui/shticker/karts/"
const _MAPS := "res://assets/racing/maps/"
const _RED := Color(0.92, 0.28, 0.25)
const _BLUE := Color(0.25, 0.6, 0.95)
const _AMBER := Color(0.95, 0.66, 0.2)
const _GENRES: Array[Color] = [Color(0.93, 0.4, 0.34), Color(0.4, 0.75, 0.35), Color(0.45, 0.55, 0.92)]
const _GENRE_NAMES: PackedStringArray = ["Speedway", "Rural", "Urban"]
const _SHELVES: PackedStringArray = ["Races Qualified", "Races Won", "Grand Prix"]
const _MOST := 40
const _CATEGORIES: Array[Dictionary] = [
	{"key": "eBlockButton", "kind": "hood", "word": "Hood"},
	{"key": "spoilerButton", "kind": "trunk", "word": "Trunk"},
	{"key": "frontButton", "kind": "front", "word": "Front Wheel"},
	{"key": "rearButton", "kind": "back", "word": "Back Wheel"},
	{"key": "rimButton", "kind": "rim", "word": "Rim"},
	{"key": "decalButton", "kind": "decal", "word": "Decal"},
	{"key": "paintKartButton", "kind": "color", "word": "Kart Color"},
	{"key": "paintAccessoryButton", "kind": "accent", "word": "Accessory Color"},
]


## The kart on its turntable. Dragging turns it.
class Stage extends _SharpView:
	var turned: Callable

	func _gui_input(event: InputEvent) -> void:
		var move := event as InputEventMouseMotion
		if move != null and move.button_mask & MOUSE_BUTTON_MASK_LEFT:
			turned.call(move.relative.x * 0.012)
			accept_event()


var _frame: Sketch
var _stage := Stage.new()
var _view: SubViewport
var _camera: Camera3D
var _kart: Node3D
var _yaw := deg_to_rad(-35.0)
var _left := FORM.Arrow.new()
var _right := FORM.Arrow.new()
var _none: Sketch
var _cats: Array[Tile] = []
var _heading: Sketch
var _parts := Shelf.new()
var _rows: Array = []
var _delete := FORM.Push.new("Delete", FORM.RED)
var _keep := FORM.Push.new("Keep", FORM.GREEN)
var _asking := false
var _kind := "hood"
var _shot_view: SubViewport
var _shot_camera: Camera3D
var _pictures: Dictionary = {}
## Kept, because a picture that nothing holds is gone before it reaches the screen.
var _files: Dictionary = {}
var _drawing := false
var _tracks: Array[Tile] = []
var _record_line: Sketch
var _prizes: Array[Tile] = []
var _shelf_names: Array[Sketch] = []
var _prize_line: Sketch
var _prize := 0


func _init() -> void:
	build("Karts", [
		["Customize", FORM.icon("kart"), _RED, "Kart Customizer"],
		["Records", FORM.icon("watch"), _BLUE, "Personal Best Records"],
		["Trophies", FORM.icon("trophy"), _AMBER, "Racing Trophies"],
	])
	_build_kart()
	for at: int in _RULES.TRACK_IDS.size():
		var tile := Tile.new(_GENRES[_RULES.genre(_RULES.TRACK_IDS[at])], _draw_track, at)
		tile.mouse_filter = MOUSE_FILTER_IGNORE
		sheets[1].add_child(tile)
		_tracks.append(tile)
	_record_line = _add(1, _draw_record_line)
	for at: int in 33:
		var tile := Tile.new(_AMBER, _draw_prize, at)
		tile.pressed.connect(_choose_prize.bind(at))
		tile.mouse_entered.connect(_choose_prize.bind(at))
		sheets[2].add_child(tile)
		_prizes.append(tile)
	for at: int in _SHELVES.size():
		_shelf_names.append(_add(2, _draw_shelf_name.bind(at)))
	_prize_line = _add(2, _draw_prize_line)


func _add(sheet: int, how: Callable) -> Sketch:
	var made := Sketch.new(how)
	sheets[sheet].add_child(made)
	return made


func _build_kart() -> void:
	_frame = _add(0, _draw_frame)
	# The book is made in every playground, street, and shop. Without a world of its own
	# this kart is part of that place and sits on its origin.
	_view = _world(false)
	_camera = _view.get_node("Camera") as Camera3D
	_camera.fov = 28.0
	_stage.mouse_default_cursor_shape = Control.CURSOR_DRAG
	_stage.turned = func(by: float) -> void: _turn(by)
	_stage.add_child(_view)
	sheets[0].add_child(_stage)
	_left.left = true
	for arrow: FORM.Arrow in [_left, _right]:
		arrow.tint = _RED
		arrow.tooltip_text = "Hold to turn the kart"
		sheets[0].add_child(arrow)
	_none = _add(0, _draw_none)
	for at: int in _CATEGORIES.size():
		var tile := Tile.new(_RED, _draw_category, at)
		tile.tooltip_text = String(_CATEGORIES[at]["word"])
		tile.pressed.connect(_select.bind(String(_CATEGORIES[at]["kind"])))
		sheets[0].add_child(tile)
		_cats.append(tile)
	_heading = _add(0, _draw_heading)
	sheets[0].add_child(_parts)
	for at: int in _MOST:
		var tile := Tile.new(_RED, _draw_part, at)
		tile.pressed.connect(_wear.bind(at))
		_parts.add(tile)
	_delete.pressed.connect(_press_delete)
	_keep.pressed.connect(func() -> void:
		_asking = false
		fill()
	)
	sheets[0].add_child(_delete)
	sheets[0].add_child(_keep)
	_shot_view = _world(true)
	_shot_view.size = Vector2i(160, 160)
	_shot_camera = _shot_view.get_node("Camera") as Camera3D
	_shot_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_shot_camera.near = 0.01
	add_child(_shot_view)


func _world(clear: bool) -> SubViewport:
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED if clear else SubViewport.UPDATE_WHEN_VISIBLE
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.current = true
	view.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 25, 0)
	view.add_child(light)
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.75)
	sky.environment = env
	view.add_child(sky)
	return view


func seat() -> void:
	var half := room.size.x * 0.52
	_frame.put(Rect2(room.position, Vector2(half, room.size.y)))
	var foot := px * 3.0
	_stage.position = room.position + Vector2(9.0, 9.0)
	_stage.size = Vector2(half - 21.0, room.size.y - foot - 20.0)
	_none.put(Rect2(_stage.position, _stage.size))
	var by := px * 2.2
	_left.put(Rect2(_stage.position + Vector2(6.0, _stage.size.y - by - 6.0), Vector2(by, by)), px)
	_right.put(Rect2(_stage.position + _stage.size - Vector2(by + 6.0, by + 6.0), Vector2(by, by)), px)
	var x := room.position.x + half + 6.0
	var wide := room.size.x - half - 6.0
	var cell := wide / 8.0
	for tile: Tile in _cats:
		tile.put(Rect2(x + cell * float(tile.at), room.position.y, cell - 2.0, cell + 1.0), px)
	var y := room.position.y + cell + 5.0
	_heading.put(Rect2(x, y, wide, px * 1.8))
	var button := px * 2.3
	y += px * 1.9
	_parts.put(Rect2(x, y, wide, room.end.y - y - button - 6.0), 3, px * 6.0, px)
	_keep.put(Rect2(x, room.end.y - button, wide * 0.48, button), px)
	_delete.put(Rect2(x + (wide * 0.52 if _asking else wide * 0.2), room.end.y - button, wide * (0.48 if _asking else 0.6), button), px)
	var columns := 3.0
	var line_h := px * 1.9
	var card := Vector2(room.size.x / columns, (room.size.y - line_h) / 4.0)
	for tile: Tile in _tracks:
		tile.put(Rect2(room.position + Vector2(floorf(float(tile.at) / 4.0), float(tile.at % 4)) * card, card - Vector2(6.0, 6.0)), px)
	_record_line.put(Rect2(room.position.x, room.end.y - line_h, room.size.x, line_h))
	_seat_prizes()


func _seat_prizes() -> void:
	var name_h := px * 1.45
	var line_h := px * 2.6
	var cups := room.size.x * 0.17
	var wide := room.size.x - cups - 6.0
	var tall := (room.size.y - line_h) / 3.0
	for tile: Tile in _prizes:
		if tile.at >= 30:
			tile.put(Rect2(room.position.x + wide + 6.0, room.position.y + float(tile.at - 30) * tall, cups, tall - 5.0), px)
			continue
		var cell := wide / 10.0
		tile.put(Rect2(room.position.x + cell * float(tile.at % 10), room.position.y + floorf(float(tile.at) / 10.0) * tall + name_h, cell - 3.0, tall - name_h - 5.0), px)
	for at: int in _shelf_names.size():
		_shelf_names[at].put(Rect2(room.position.x, room.position.y + tall * float(at), wide, name_h))
	_prize_line.put(Rect2(room.position.x, room.end.y - line_h, room.size.x, line_h))


func fill() -> void:
	var has := _GARAGE.has_kart()
	_none.visible = not has
	_stage.visible = has
	_left.visible = has
	_right.visible = has
	_parts.visible = has
	_rows = _owned() if has else []
	var worn := _worn()
	for tile: Tile in _parts.tiles:
		tile.visible = tile.at < _rows.size()
		if tile.visible:
			var id := int(_rows[tile.at].get("id", -1))
			tile.show_as(false, id == worn or (_kind == "rim" and id == 40 and worn < 0))
			tile.tooltip_text = _name_of(_rows[tile.at])
	for tile: Tile in _cats:
		tile.show_as(not has, has and String(_CATEGORIES[tile.at]["kind"]) == _kind)
	var can_delete := has and worn >= 0 and _GARAGE.owns(worn)
	if not can_delete:
		_asking = false
	_delete.visible = can_delete
	_delete.say("Yes, delete it" if _asking else "Delete this part")
	_keep.visible = _asking
	for tile: Tile in _tracks:
		tile.show_as(_GARAGE.personal_best(_RULES.TRACK_IDS[tile.at]) <= 0.0, false)
	_show_prizes()
	for sketch: Sketch in [_frame, _heading, _record_line]:
		sketch.queue_redraw()
	if room.size.y > 2.0:
		seat()
	if is_visible_in_tree():
		_show_kart()
		_draw_pictures()


func _show_prizes() -> void:
	var flags := _GARAGE.trophy_flags()
	for tile: Tile in _prizes:
		tile.show_as(int(flags[tile.at]) != 1, tile.at == _prize)
	_prize_line.queue_redraw()


func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or not is_node_ready():
		return
	_asking = false
	if is_visible_in_tree():
		_show_kart()
		_draw_pictures()


func _process(delta: float) -> void:
	if _kart == null or not is_visible_in_tree() or tab != 0:
		return
	var way := float(_right.button_pressed) - float(_left.button_pressed)
	if way != 0.0:
		_turn(way * deg_to_rad(110.0) * delta)


func _turn(by: float) -> void:
	_yaw += by
	if _kart != null:
		_kart.rotation.y = _yaw


func _select(kind: String) -> void:
	_kind = kind
	_asking = false
	fill()


func _wear(at: int) -> void:
	_asking = false
	if at < _rows.size():
		_GARAGE.equip(_field(), int(_rows[at].get("id", -1)))
	fill()


## Asks once before a part is gone for good.
func _press_delete() -> void:
	if not _asking:
		_asking = true
	else:
		_asking = false
		var worn := _worn()
		if worn >= 0 and _GARAGE.owns(worn):
			_GARAGE.delete_accessory(worn)
	fill()


func _worn() -> int:
	return int(_GARAGE.dna()[_field()]) if _GARAGE.has_kart() else -1


func _word() -> String:
	for row: Dictionary in _CATEGORIES:
		if String(row["kind"]) == _kind:
			return String(row["word"])
	return "Accessory"


func _field() -> int:
	if _kind == "accent":
		return 2
	if _kind == "color":
		return 1
	return _MODEL.field_for(_kind)


## Everything of this kind the toon owns. The plain one is first.
func _owned() -> Array:
	var rows: Array = [{"id": -1}]
	for card: Variant in _MODEL.of_kind("color" if _kind == "accent" else _kind):
		if not (card is Dictionary):
			continue
		var id := int((card as Dictionary).get("id", -1))
		if _kind == "rim" and id == 40:
			rows[0] = card
		elif _GARAGE.owns(id):
			rows.append(card)
	return rows.slice(0, _MOST)


func _name_of(card: Dictionary) -> String:
	if int(card.get("id", -1)) >= 0:
		return String(card.get("name", "Accessory"))
	return "Plain" if _kind in ["color", "accent"] else "None"


func _show_kart() -> void:
	if _kart != null:
		_kart.free()
		_kart = null
	if not _GARAGE.has_kart():
		return
	_kart = _MODEL.build()
	_kart.rotation.y = _yaw
	_view.add_child(_kart)
	_camera.look_at_from_position(Vector3(0, 2.2, 8.5 if _GARAGE.body_type() == 2 else 7.0), Vector3(0, 0.7, 0), Vector3.UP)


## The parts have models, and their pictures are taken one a frame.
func _draw_pictures() -> void:
	if _drawing or not (_kind in ["hood", "trunk", "front", "back"]):
		return
	_drawing = true
	for card: Dictionary in _rows.duplicate():
		var id := int(card.get("id", -1))
		var key := _key(id)
		if id < 0 or _pictures.has(key):
			continue
		var piece := _MODEL.part(id, int(_GARAGE.dna()[2]))
		if piece == null:
			_pictures[key] = null
			continue
		_shot_view.add_child(piece)
		_aim(piece, id)
		_shot_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		var image := _shot_view.get_texture().get_image()
		piece.queue_free()
		_shot_view.remove_child(piece)
		_pictures[key] = ImageTexture.create_from_image(image) if image != null and not image.is_empty() else null
		for tile: Tile in _parts.tiles:
			tile.queue_redraw()
	_drawing = false
	# Another kind may have been opened while these were drawn.
	for card: Dictionary in _rows:
		if int(card.get("id", -1)) >= 0 and _kind in ["hood", "trunk", "front", "back"] and not _pictures.has(_key(int(card["id"]))):
			_draw_pictures()
			return


## The same part looks different in another accessory color.
func _key(id: int) -> String:
	return "%d %d" % [id, int(_GARAGE.dna()[2])]


func _aim(piece: Node3D, id: int) -> void:
	var bounds := AABB()
	var started := false
	for node: Node in piece.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var box := mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(box) if started else box
		started = true
	var reach := maxf(bounds.size.length(), 0.05)
	_shot_camera.size = reach * 0.95
	_shot_camera.far = reach * 6.0
	# Spare tires and the pieces for the back wheels are only finished on the side that
	# faces away from the driver. Splash Fenders face outward.
	var from := Vector3(0.6, 0.45, 1.0)
	if id == 28:
		from = Vector3(-1.0, 0.35, -0.3)
	elif id == 12 or id == 17 or id >= 27:
		from.z = -1.0
	_shot_camera.look_at_from_position(bounds.get_center() + from.normalized() * reach * 2.0, bounds.get_center(), Vector3.UP)


func _file(path: String) -> Texture2D:
	if not _files.has(path):
		_files[path] = load(path) as Texture2D
	return _files[path]


func _draw_frame(on: Sketch) -> void:
	panel(on, _RED)
	var view := Rect2(9.0, 9.0, on.size.x - 21.0, on.size.y - px * 3.0 - 20.0)
	ART.shape(on, view, 10.0, Color(0.62, 0.86, 1.0), Color(0.95, 0.98, 1.0), FORM.INK, 2.4)
	if _GARAGE.has_kart():
		var floor_at := Vector2(view.get_center().x, view.end.y - view.size.y * 0.24)
		on.draw_set_transform(floor_at, 0.0, Vector2(1.0, 0.3))
		on.draw_circle(Vector2.ZERO, view.size.x * 0.44, FORM.INK, true, -1.0, true)
		on.draw_circle(Vector2.ZERO, view.size.x * 0.43, Color(0.78, 0.8, 0.88), true, -1.0, true)
		on.draw_circle(Vector2.ZERO, view.size.x * 0.36, Color(0.88, 0.9, 0.95), true, -1.0, true)
		on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var y := on.size.y - px * 2.0
	ART.fit(on, "%d tickets" % _GARAGE.tickets(), Vector2(18.0, y), int(px * 1.1), on.size.x * 0.44, FORM.INK, 0.0)
	ART.fit(on, "%d of %d parts" % [_GARAGE.owned().size(), _RULES.MAX_ACCESSORIES], Vector2(on.size.x - 20.0, y), int(px * 1.1), on.size.x * 0.44, FORM.INK, 1.0)


func _draw_none(on: Sketch) -> void:
	var side := on.size.y * 0.5
	on.draw_texture_rect(FORM.icon("kart"), Rect2((on.size.x - side) * 0.5, on.size.y * 0.08, side, side), false, Color(1.0, 1.0, 1.0, 0.5))
	prose(on, "You need a kart first! Try asking one of the clerks in the Kart Shop.", Rect2(16.0, on.size.y * 0.62, on.size.x - 32.0, on.size.y * 0.32), int(px * 1.15))


func _draw_category(tile: Tile) -> void:
	var box := tile.inside().grow(-3.0)
	var side := minf(box.size.x, box.size.y)
	var picture := _file(_DIR + String(_CATEGORIES[tile.at]["key"]) + "_up.png")
	tile.draw_texture_rect(picture, Rect2(box.get_center() - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color(1.0, 1.0, 1.0, 0.5 if tile.dull else 1.0))


func _draw_heading(on: Sketch) -> void:
	var words := "%s, %d to pick from" % [_word(), _rows.size()]
	if not _GARAGE.has_kart():
		words = "No kart yet"
	elif _rows.size() == 1:
		words = "No %s parts yet" % _word() if not (_kind in ["color", "accent"]) else "No %s paint yet" % _word()
	if _asking:
		words = "Delete this part for good?"
	ART.fit(on, words, on.size * 0.5, int(px * 1.1), on.size.x - 8.0, FORM.RED.darkened(0.3) if _asking else FORM.INK)


func _draw_part(tile: Tile) -> void:
	if tile.at >= _rows.size():
		return
	var card: Dictionary = _rows[tile.at]
	var id := int(card.get("id", -1))
	var box := tile.inside()
	var side := minf(box.size.x * 0.8, box.size.y * 0.62)
	var spot := Rect2(box.get_center().x - side * 0.5, box.position.y + box.size.y * 0.08, side, side)
	var picture: Texture2D = null
	if _kind == "rim":
		picture = _file(_MAPS + String(card.get("tex", "kart_Rim_1")) + ".png")
	elif _kind == "decal" and id >= 0:
		picture = _file("%skart%d_HoodDecal_%d.png" % [_MAPS, clampi(_GARAGE.body_type(), 0, 2) + 1, int(card.get("decal", 0))])
	elif id >= 0:
		picture = _pictures.get(_key(id)) as Texture2D
	if _kind in ["color", "accent"]:
		_draw_paint(tile, spot, card)
	elif picture != null:
		tile.draw_texture_rect(picture, spot, false)
	elif id < 0:
		var by := side * 0.34
		tile.draw_arc(spot.get_center(), by, 0.0, TAU, 40, FORM.RED, by * 0.26, true)
		tile.draw_line(spot.get_center() - Vector2(by, by) * 0.7, spot.get_center() + Vector2(by, by) * 0.7, FORM.RED, by * 0.26, true)
	ART.fit(tile, _name_of(card), Vector2(box.get_center().x, box.size.y * 0.86), int(px * 0.9), box.size.x - 6.0, FORM.INK)


## A paint can in this color.
func _draw_paint(on: CanvasItem, area: Rect2, card: Dictionary) -> void:
	var paint := Color.WHITE
	var parts: Variant = card.get("color", [])
	if int(card.get("id", -1)) >= 0 and parts is Array and (parts as Array).size() >= 3:
		paint = Color(float(parts[0]), float(parts[1]), float(parts[2]))
	var the_size := area.size.x
	var middle := area.get_center() - Vector2(0.0, the_size * 0.04)
	var wide := the_size * 0.3
	var top := middle.y - the_size * 0.18
	on.draw_arc(Vector2(middle.x, top), wide, PI, TAU, 32, FORM.INK, the_size * 0.045, true)
	ART.shape(on, Rect2(middle.x - wide, top, wide * 2.0, the_size * 0.54), the_size * 0.07, Color(0.93, 0.94, 0.97), Color(0.68, 0.7, 0.78), FORM.INK, 2.0)
	on.draw_rect(Rect2(middle.x - wide + 1.0, top + the_size * 0.17, wide * 2.0 - 2.0, the_size * 0.24), paint)
	on.draw_set_transform(Vector2(middle.x, top), 0.0, Vector2(1.0, 0.3))
	on.draw_circle(Vector2.ZERO, wide, FORM.INK, true, -1.0, true)
	on.draw_circle(Vector2.ZERO, wide * 0.88, paint, true, -1.0, true)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_track(tile: Tile) -> void:
	var box := tile.inside()
	var id := _RULES.TRACK_IDS[tile.at]
	var best := _GARAGE.personal_best(id)
	var need := _RULES.qualifying(id)
	var side := box.size.y * 0.66
	var hub := Vector2(9.0 + side * 0.5, box.get_center().y)
	tile.draw_texture_rect(FORM.icon("watch"), Rect2(hub - Vector2(side, side) * 0.5, Vector2(side, side)), false, Color.WHITE if best > 0.0 else Color(1.0, 1.0, 1.0, 0.4))
	var x := side + 16.0
	var wide := box.end.x - x - 8.0
	ART.fit(tile, _RULES.track_name(id), Vector2(x, box.size.y * 0.2), px, wide, FORM.INK, 0.0)
	ART.fit(tile, _RULES.clock(best) if best > 0.0 else "Not raced yet", Vector2(x, box.size.y * 0.5), int(px * 1.25) if best > 0.0 else px, wide, FORM.INK if best > 0.0 else Color(FORM.INK, 0.6), 0.0)
	ART.fit(tile, "Qualify in %s" % _RULES.clock(need), Vector2(x, box.size.y * 0.8), int(px * 0.88), wide, Color(FORM.INK, 0.75), 0.0)
	if best > 0.0 and best <= need:
		check(tile, Vector2(box.end.x - px * 1.1, box.size.y * 0.5), px * 0.7)


func _draw_record_line(on: Sketch) -> void:
	var done := 0
	for id: int in _RULES.TRACK_IDS:
		var best := _GARAGE.personal_best(id)
		if best > 0.0 and best <= _RULES.qualifying(id):
			done += 1
	ART.fit(on, "Speedway, Rural and Urban tracks. You have a qualifying time on %d of %d." % [done, _RULES.TRACK_IDS.size()], on.size * Vector2(0.5, 0.58), px, on.size.x - 12.0, FORM.INK)


func _choose_prize(at: int) -> void:
	if _prize != at:
		_prize = at
		_show_prizes()


func _draw_prize(tile: Tile) -> void:
	var box := tile.inside()
	var side := minf(box.size.x, box.size.y) * (0.92 if tile.at < 30 else 0.86)
	var spot := Rect2(box.get_center() - Vector2(side, side) * 0.5, Vector2(side, side))
	if tile.dull:
		mystery(tile, box.get_center(), minf(side * 0.7, px * 2.6), FORM.GREY)
	else:
		_TROPHY.paint(tile, spot, tile.at)


func _draw_shelf_name(on: Sketch, at: int) -> void:
	var flags := _GARAGE.trophy_flags()
	var have := flags.slice(at * 10, at * 10 + 10).count(1) + flags.slice(at * 10, at * 10 + 10).count(1.0)
	ART.fit(on, _SHELVES[at], Vector2(6.0, on.size.y * 0.5), px, on.size.x * 0.6, _AMBER.darkened(0.55), 0.0)
	ART.fit(on, "%d of 10" % have, Vector2(on.size.x - 8.0, on.size.y * 0.5), px, on.size.x * 0.3, _AMBER.darkened(0.55), 1.0)


func _draw_prize_line(on: Sketch) -> void:
	var won := int(_GARAGE.trophy_flags()[_prize]) == 1
	ART.fit(on, "Trophy %d: %s" % [_prize + 1, _RULES.trophy_text(_prize)], on.size * Vector2(0.5, 0.35), int(px * 1.1), on.size.x - 12.0, FORM.INK)
	ART.fit(on, "You won this one!" if won else "Not won yet", on.size * Vector2(0.5, 0.82), px, on.size.x - 12.0, FORM.GREEN.darkened(0.45) if won else Color(FORM.INK, 0.65))
