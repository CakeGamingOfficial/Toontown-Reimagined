extends Control

## The Shticker Book's map, one painting. map_places.gd says where each place is on it, so
## a place can hide under clouds and swell under the mouse without touching this script.

signal picked(zone: int)

const _PLACES := preload("res://scenes/shticker/map_places.gd")
const _LAND := preload("res://assets/gui/worldmap/land.webp")
const _GLOW := preload("res://scenes/shticker/map_glow.gdshader")
const _WIDE_CLOUDS: Array[Texture2D] = [preload("res://assets/gui/worldmap/cloud_wide_a.png"), preload("res://assets/gui/worldmap/cloud_wide_b.png")]
const _TALL_CLOUDS: Array[Texture2D] = [preload("res://assets/gui/worldmap/cloud_tall_a.png"), preload("res://assets/gui/worldmap/cloud_tall_b.png")]
const _CASE := preload("res://assets/gui/worldmap/hideout.svg")
const _PIN := preload("res://assets/gui/worldmap/pin.png")
const _WORD := preload("res://scenes/shticker/map_word.gd")
const _KNOW := preload("res://scenes/know_how/know_how.gd")
const _SHEET := preload("res://scenes/shticker/book_sheet.gd")
const _GOING := Color(1.0, 0.88, 0.25)
const _PIN_WIDE := 78.0
## How big the star on a street is, and how near the mouse must be to it, on the sheet.
const _STAR_BIG := 21.0
const _STAR_NEAR := 30.0
## How near the mouse must be to a tunnel, on the sheet.
const _GATE_NEAR := 42.0

## How much land around a place swells with it, on the sheet.
const _GLOW_ROOM := 26.0
const _FOG_ROOM := 40.0

var _land := TextureRect.new()
var _pictures: Array[TextureRect] = []
var _clouds: Array[TextureRect] = []
var _names: Array[_WORD] = []
var _seen: Array[bool] = []
var _open: Array[bool] = []
var _gates := PackedVector2Array()
var _street := _WORD.new()
## The Hideout: its case in the grass, the words over it, whether it shows, and whether the mouse is on it.
var _case := TextureRect.new()
var _case_word := _WORD.new()
var _case_grown := 0.0
var _at_case := false
## The streets that the Local Hero skill opens: {"zone", "name", "at"}. Each one has a star on its road.
var _stars: Array[Dictionary] = []
var _star_sheet := Control.new()
var _star := -1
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
		_names.append(_WORD.new())
		_seen.append(true)
		_open.append(false)
		_grown.append(0.0)
	order.sort_custom(func(a: int, b: int) -> bool: return (_PLACES.AREAS[a]["at"] as Vector2).y < (_PLACES.AREAS[b]["at"] as Vector2).y)
	for index: int in order:
		# A copy of the painting's own place. It only shows while the mouse is on it.
		var glow := ShaderMaterial.new()
		var cut := _PLACES.spot(_PLACES.AREAS[index], _GLOW_ROOM)
		glow.shader = _GLOW
		glow.set_shader_parameter("map", _LAND)
		glow.set_shader_parameter("corner", cut.position)
		glow.set_shader_parameter("span", cut.size)
		_pictures[index].texture = _LAND
		_pictures[index].material = glow
		_plain(_pictures[index])
		add_child(_pictures[index])
	for index: int in order:
		var shape: Rect2 = _PLACES.AREAS[index]["box"]
		var kinds := _WIDE_CLOUDS if shape.size.x > shape.size.y * 1.25 else _TALL_CLOUDS
		_clouds[index].texture = kinds[index % 2]
		_clouds[index].flip_h = index % 4 > 1
		_plain(_clouds[index])
		add_child(_clouds[index])
	_case.texture = _CASE
	_plain(_case)
	_case.visible = false
	add_child(_case)
	_star_sheet.mouse_filter = MOUSE_FILTER_IGNORE
	_star_sheet.draw.connect(_draw_stars)
	add_child(_star_sheet)
	_pin.texture = _PIN
	_plain(_pin)
	add_child(_pin)
	for index: int in order:
		add_child(_names[index])
	add_child(_street)
	_case_word.visible = false
	add_child(_case_word)
	for road: Dictionary in _PLACES.ROADS:
		_gates.append(_PLACES.gate(road))
	mouse_exited.connect(_leave)


func _plain(picture: TextureRect) -> void:
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_SCALE
	picture.mouse_filter = MOUSE_FILTER_IGNORE


## zone: the playground, street or Cog headquarters the Toon is in. The estate has no
## place on the map, so the pin hides there.
func refresh(tasks: ToonTasks, zone: int, guided: bool) -> void:
	for index: int in _PLACES.AREAS.size():
		var hood := int(_PLACES.AREAS[index]["zone"])
		_seen[index] = hood == 2000 or (tasks != null and tasks.has_visited(hood))
		_open[index] = not guided and tasks != null and tasks.has_teleport(hood)
		_clouds[index].visible = not _seen[index]
	_case.visible = not guided and tasks != null and tasks.has_teleport(_PLACES.HIDEOUT)
	_at_case = false
	_case_grown = 0.0
	_stars.clear()
	_star = -1
	var hoods: Array[int] = [] if guided else _KNOW.hero_hoods(tasks)
	for road: Dictionary in _PLACES.ROADS:
		for side: int in (road["zones"] as Array).size():
			var street := int(road["zones"][side])
			if hoods.has(street - posmod(street, 1000)):
				_stars.append({"zone": street, "name": String(road["streets"][side]), "at": _PLACES.mark(street)})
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
		if _clouds[index].visible:
			_set_cloud(index)
	var swell := 1.0 if _at_case else 0.0
	if not is_equal_approx(_case_grown, swell):
		_case_grown = move_toward(_case_grown, swell, delta * 7.0)
		_set_case()
	_set_pin()
	if not _stars.is_empty():
		_star_sheet.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_find((event as InputEventMouseMotion).position)
		return
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	_find(press.position)
	if _at_case:
		accept_event()
		picked.emit(_PLACES.HIDEOUT)
	elif _star >= 0:
		accept_event()
		picked.emit(int(_stars[_star]["zone"]))
	elif _pointed >= 0 and _open[_pointed]:
		accept_event()
		picked.emit(int(_PLACES.AREAS[_pointed]["zone"]))


## The place under the mouse is the one whose middle is nearest for its size.
func _find(at: Vector2) -> void:
	var share := at / size
	var on_case := _case.visible and _PLACES.HIDEOUT_BOX.has_point(share * _PLACES.SHEET)
	if on_case != _at_case:
		_at_case = on_case
		_pointed = -2
	var star := -1
	var close := _STAR_NEAR
	for index: int in _stars.size():
		var gap := (share * _PLACES.SHEET).distance_to(_stars[index]["at"] as Vector2)
		if gap < close and not on_case:
			close = gap
			star = index
	if star != _star:
		_star = star
		_pointed = -2
	if on_case or star >= 0:
		_point(-1, -1)
		return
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


func _leave() -> void:
	if _at_case or _star >= 0:
		_at_case = false
		_star = -1
		_pointed = -2
	_point(-1, -1)


func _point(place: int, road: int) -> void:
	if place == _pointed and road == _road:
		return
	_pointed = place
	_road = road
	mouse_default_cursor_shape = CURSOR_POINTING_HAND if _at_case or _star >= 0 or (place >= 0 and _open[place]) else CURSOR_ARROW
	_arrange()


func _arrange() -> void:
	_land.size = size
	_star_sheet.size = size
	for index: int in _PLACES.AREAS.size():
		_set_picture(index)
		_set_name(index)
	_set_street()
	_set_case()
	_set_pin()


## The painted place swells a little from its bottom edge.
func _set_picture(index: int) -> void:
	var rect := _PLACES.spot(_PLACES.AREAS[index], _GLOW_ROOM)
	var picture := _pictures[index]
	picture.visible = _grown[index] > 0.0
	picture.position = rect.position * size
	picture.size = rect.size * size
	picture.pivot_offset = picture.size * Vector2(0.5, 0.85)
	picture.scale = Vector2.ONE * (1.0 + 0.07 * _grown[index])
	(picture.material as ShaderMaterial).set_shader_parameter("light", _grown[index])
	_set_cloud(index)


## Each cloud drifts a little from side to side at its own time.
func _set_cloud(index: int) -> void:
	var hidden := _PLACES.spot(_PLACES.AREAS[index], _FOG_ROOM)
	var drift := Vector2(sin(_clock * 0.5 + float(index) * 1.7) * 5.0, sin(_clock * 0.37 + float(index)) * 2.0)
	_clouds[index].position = (hidden.position + drift / _PLACES.SHEET) * size
	_clouds[index].size = hidden.size * size
	_clouds[index].modulate.a = 1.0 - 0.6 * _grown[index]


func _set_name(index: int) -> void:
	var row := _PLACES.AREAS[index]
	var label := _names[index]
	# The painting speaks for itself. Words only come up over a place to teleport to.
	label.visible = index == _pointed and _open[index]
	if not label.visible:
		return
	var edges: Rect2 = row["box"]
	_write(label, "Go To\n" + String(row["name"]), ToonGui.sign_font(), _GOING, edges.get_center(), 38.0, 0.5)


func _set_case() -> void:
	if not _case.visible:
		_case_word.visible = false
		return
	var box := _PLACES.spot({"box": _PLACES.HIDEOUT_BOX})
	_case.position = box.position * size
	_case.size = box.size * size
	_case.pivot_offset = _case.size * Vector2(0.5, 0.9)
	_case.scale = Vector2.ONE * (1.0 + 0.16 * _case_grown)
	_case_word.visible = _at_case
	if _at_case:
		_write(_case_word, "Go To\n" + _PLACES.HIDEOUT_NAME, ToonGui.sign_font(), _GOING, _PLACES.HIDEOUT_BOX.get_center(), 38.0, 0.5)


func _set_street() -> void:
	_street.visible = _road >= 0 or _star >= 0
	if _star >= 0:
		_write(_street, "Go To\n" + String(_stars[_star]["name"]), ToonGui.sign_font(), _GOING, _stars[_star]["at"] as Vector2 + Vector2(0.0, 30.0), 32.0, 0.0)
		return
	if _road < 0:
		return
	var words := "\n".join(PackedStringArray(_PLACES.ROADS[_road]["streets"] as Array))
	_write(_street, words, ToonGui.font(), Color.WHITE, _gates[_road] + Vector2(0.0, 24.0), 32.0, 0.0)


## Words on the sheet, kept inside the frame. hang: how much of them is above the point.
func _write(label: _WORD, words: String, face: Font, tint: Color, at: Vector2, tall: float, hang: float) -> void:
	label.write(words, face, maxi(roundi(tall * size.y / _PLACES.SHEET.y), 11), tint)
	var room := label.size
	var edge := Vector2(size.x * 0.024, size.y * 0.03)
	var corner := at * size / _PLACES.SHEET - Vector2(room.x * 0.5, room.y * hang)
	label.position = corner.clamp(edge, (size - edge - room).max(edge)).round()


func _set_pin() -> void:
	if _pin_at == Vector2.INF:
		return
	var wide := _PIN_WIDE * size.x / _PLACES.SHEET.x
	_pin.size = Vector2(wide, wide * _PIN.get_height() / _PIN.get_width())
	var hop := absf(sin(_clock * 2.6)) * wide * 0.28
	# It steps aside for the words over the place it stands on.
	_pin.modulate.a = 0.0 if (_at_case and _PLACES.HIDEOUT_BOX.has_point(_pin_at)) or _pointed >= 0 and _open[_pointed] and _PLACES.spot(_PLACES.AREAS[_pointed]).has_point(_pin_at / _PLACES.SHEET) else 1.0
	_pin.position = _pin_at * size / _PLACES.SHEET - Vector2(wide * 0.5, _pin.size.y + hop)


func _draw_stars() -> void:
	var k := size.x / _PLACES.SHEET.x
	for index: int in _stars.size():
		var big := _STAR_BIG * (1.35 if index == _star else 1.0 + 0.07 * sin(_clock * 3.0 + float(index)))
		_SHEET.star(_star_sheet, (_stars[index]["at"] as Vector2) * k, big * k, _GOING)
