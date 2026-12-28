extends Control

## The Shticker Book's map. The land and its roads are one picture. Every place in
## map_places.gd stands on it as a picture of its own, so a place can hide under
## clouds, light up under the mouse, and be added without touching this script.

signal picked(zone: int)

const _PLACES := preload("res://scenes/shticker/map_places.gd")
const _LAND := preload("res://assets/gui/worldmap/land.webp")
const _FOG := preload("res://assets/gui/worldmap/fog.png")
const _PIN := preload("res://assets/gui/worldmap/pin.png")
const _FONT := preload("res://assets/toons/fonts/LilitaOne-Regular.ttf")
const _INK := Color(0.16, 0.11, 0.24)
const _GOING := Color(1.0, 0.88, 0.25)
const _PIN_WIDE := 78.0
## How near the mouse must be to a tunnel, on the sheet.
const _GATE_NEAR := 42.0

var _land := TextureRect.new()
var _pictures: Array[TextureRect] = []
var _clouds: Array[TextureRect] = []
var _names: Array[Label] = []
var _seen: Array[bool] = []
var _open: Array[bool] = []
var _gates := PackedVector2Array()
var _street := Label.new()
var _pin := TextureRect.new()
var _pin_at := Vector2.INF
var _pointed := -1
var _road := -1
var _grown: Array[float] = []
var _clock := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	_land.texture = _LAND
	_plain(_land)
	add_child(_land)
	# Back to front, so a tall roof never covers the place in front of it.
	var order: Array[int] = []
	for index: int in _PLACES.AREAS.size():
		order.append(index)
		_pictures.append(TextureRect.new())
		_clouds.append(TextureRect.new())
		_names.append(Label.new())
		_seen.append(true)
		_open.append(false)
		_grown.append(0.0)
	order.sort_custom(func(a: int, b: int) -> bool: return (_PLACES.AREAS[a]["at"] as Vector2).y < (_PLACES.AREAS[b]["at"] as Vector2).y)
	for index: int in order:
		_pictures[index].texture = load(_PLACES.PICTURES + String(_PLACES.AREAS[index]["picture"]) + ".png") as Texture2D
		_plain(_pictures[index])
		add_child(_pictures[index])
	for index: int in order:
		_clouds[index].texture = _FOG
		_clouds[index].flip_h = index % 2 == 1
		_plain(_clouds[index])
		add_child(_clouds[index])
	_pin.texture = _PIN
	_plain(_pin)
	add_child(_pin)
	for index: int in order:
		_names[index].text = String(_PLACES.AREAS[index]["name"])
		_word(_names[index])
		add_child(_names[index])
	_word(_street)
	add_child(_street)
	for road: Dictionary in _PLACES.ROADS:
		_gates.append(_PLACES.gate(road))
	mouse_exited.connect(_point.bind(-1, -1))


func _plain(picture: TextureRect) -> void:
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.mouse_filter = MOUSE_FILTER_IGNORE


func _word(label: Label) -> void:
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", _FONT)
	label.add_theme_color_override("font_outline_color", _INK)
	label.add_theme_constant_override("line_spacing", -2)


## zone: the playground, street or Cog headquarters the Toon is in. The estate has no
## place on the map, so the pin hides there.
func refresh(tasks: ToonTasks, zone: int, guided: bool) -> void:
	for index: int in _PLACES.AREAS.size():
		var hood := int(_PLACES.AREAS[index]["zone"])
		_seen[index] = hood == 2000 or (tasks != null and tasks.has_visited(hood))
		_open[index] = not guided and tasks != null and tasks.has_teleport(hood)
		_clouds[index].visible = not _seen[index]
	_pin_at = _PLACES.mark(zone if zone > 0 else 2000)
	_pin.visible = _pin_at != Vector2.INF
	_pointed = -1
	_road = -1
	_grown.fill(0.0)
	_arrange()


## The largest map that fits the page, in its middle.
func fit(page: Vector2) -> void:
	var shape := _PLACES.SHEET.x / _PLACES.SHEET.y
	size = Vector2(minf(page.x, page.y * shape), minf(page.y, page.x / shape))
	position = (page - size) * 0.5
	_arrange()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	for index: int in _grown.size():
		var goal := 1.0 if index == _pointed else 0.0
		if not is_equal_approx(_grown[index], goal):
			_grown[index] = move_toward(_grown[index], goal, delta * 7.0)
			_set_picture(index)
	_set_pin()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_find((event as InputEventMouseMotion).position)
		return
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	_find(press.position)
	if _pointed >= 0 and _open[_pointed]:
		accept_event()
		picked.emit(int(_PLACES.AREAS[_pointed]["zone"]))


## The place under the mouse is the one whose middle is nearest for its size.
func _find(at: Vector2) -> void:
	var share := at / size
	var best := -1
	var nearest := 1.0
	for index: int in _PLACES.AREAS.size():
		var spot := _PLACES.spot(_PLACES.AREAS[index])
		var off := (share - spot.get_center()) / (spot.size * 0.5)
		var far := maxf(absf(off.x), absf(off.y))
		if far < nearest:
			nearest = far
			best = index
	var road := -1
	var near := _GATE_NEAR
	for index: int in _gates.size():
		var away := (share * _PLACES.SHEET).distance_to(_gates[index] + Vector2(0.0, -14.0))
		if away < near and not (_PLACES.ROADS[index]["streets"] as Array).is_empty():
			near = away
			road = index
	if road >= 0 and nearest > 0.55:
		best = -1
	elif best >= 0:
		road = -1
	_point(best, road)


func _point(place: int, road: int) -> void:
	if place == _pointed and road == _road:
		return
	_pointed = place
	_road = road
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if place >= 0 and _open[place] else CURSOR_ARROW
	_arrange()


func _arrange() -> void:
	_land.size = size
	for index: int in _PLACES.AREAS.size():
		_set_picture(index)
		_set_name(index)
	_set_street()
	_set_pin()


## The picture swells a little from the bottom of its island.
func _set_picture(index: int) -> void:
	var rect := _PLACES.picture_rect(_PLACES.AREAS[index])
	var picture := _pictures[index]
	picture.position = rect.position * size
	picture.size = rect.size * size
	picture.pivot_offset = picture.size * _PLACES.MIDDLE
	picture.scale = Vector2.ONE * (1.0 + 0.07 * _grown[index])
	picture.modulate = Color.WHITE.lerp(Color(1.12, 1.12, 1.12), _grown[index])
	var cloud := _clouds[index]
	cloud.position = picture.position
	cloud.size = picture.size
	cloud.modulate.a = 1.0 - 0.7 * _grown[index]


func _set_name(index: int) -> void:
	var row := _PLACES.AREAS[index]
	var label := _names[index]
	var pointed := index == _pointed
	label.visible = _seen[index] or pointed
	var going := pointed and _open[index]
	# A long name takes two lines, so it does not run into the next place's.
	var title := String(row["name"]).replace("Dale's ", "Dale's\n")
	label.text = "Go To\n" + title if going else title
	label.add_theme_color_override("font_color", _GOING if going else Color.WHITE)
	var at: Vector2 = row["at"]
	_write(label, at + Vector2(0.0, float(row["size"]) * 0.335), 38.0 if pointed else 31.0, 0.0 if going else 0.35)


func _set_street() -> void:
	_street.visible = _road >= 0
	if _road < 0:
		return
	_street.text = "\n".join(PackedStringArray(_PLACES.ROADS[_road]["streets"] as Array))
	_street.add_theme_color_override("font_color", Color.WHITE)
	_write(_street, _gates[_road] + Vector2(0.0, 24.0), 32.0, 0.0)


## Words on the sheet, kept inside the frame. hang: how much of them is above the point.
func _write(label: Label, at: Vector2, tall: float, hang: float) -> void:
	var px := maxi(roundi(tall * size.y / _PLACES.SHEET.y), 11)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_constant_override("outline_size", maxi(roundi(px * 0.5), 6))
	label.reset_size()
	var room := label.get_combined_minimum_size()
	label.size = room
	var edge := Vector2(size.x * 0.024, size.y * 0.03)
	var corner := at * size / _PLACES.SHEET - Vector2(room.x * 0.5, room.y * hang)
	label.position = corner.clamp(edge, (size - edge - room).max(edge)).round()


func _set_pin() -> void:
	if _pin_at == Vector2.INF:
		return
	var wide := _PIN_WIDE * size.x / _PLACES.SHEET.x
	_pin.size = Vector2(wide, wide * _PIN.get_height() / _PIN.get_width())
	var hop := absf(sin(_clock * 2.6)) * wide * 0.28
	_pin.position = _pin_at * size / _PLACES.SHEET - Vector2(wide * 0.5, _pin.size.y + hop)
