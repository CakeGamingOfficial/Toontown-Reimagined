extends Control

## One of the two readouts over the Laff meter. The speed one has a graph of how
## long each frame took, and the position one has a compass. dev_console.gd puts
## them on the screen and moves them out of the way of other things.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const _LINKS := preload("res://scenes/places/tunnel_links.gd")
const SPEED := "metrics"
const PLACE := "position"
## Drawn at these sizes on a window 974 pixels tall.
const _SIZES := {
	"metrics": Vector2(260.0, 150.0), "position": Vector2(260.0, 122.0),
	"metrics small": Vector2(260.0, 32.0), "position small": Vector2(260.0, 50.0),
}
const _TINTS := {"metrics": Color(0.3, 0.68, 1.0), "position": Color(1.0, 0.66, 0.22)}
const _GOOD := Color(0.45, 0.95, 0.45)
const _FAIR := Color(1.0, 0.86, 0.3)
const _POOR := Color(1.0, 0.42, 0.36)
const _DIM := Color(0.72, 0.79, 0.95)
const _EDGE := Color(0.05, 0.05, 0.16)
const _AXES: Array[Color] = [Color(1.0, 0.52, 0.48), Color(0.52, 0.95, 0.5), Color(0.5, 0.75, 1.0)]
const _WAYS: PackedStringArray = ["N", "NW", "W", "SW", "S", "SE", "E", "NE"]
## Frames kept for the lowest speed, and how many of them the graph shows.
const _KEEP := 600
const _SHOWN := 78

var kind := SPEED
var full := true
var k := 1.0
var _frames := PackedFloat32Array()
var _next := 0
var _last := 0
var _low := 0
var _settle := 0.0
var _graph := Control.new()
var _graph_wait := 0.0
var _text_wait := 0.0
var _look_wait := 0.0
var _body: CharacterBody3D
var _actor: Node3D
var _heading := 0.0
var _heading_drawn := INF
var _path := ""
var _title := ""
var _hood := ""


func _init(which := SPEED) -> void:
	kind = which
	name = "PerformanceMetrics" if which == SPEED else "PlayerPosition"
	mouse_filter = MOUSE_FILTER_IGNORE
	# The graph and the compass needle change more often than the words do.
	_graph.mouse_filter = MOUSE_FILTER_IGNORE
	_graph.set_anchors_preset(PRESET_FULL_RECT)
	_graph.draw.connect(_draw_graph if which == SPEED else _draw_needle)
	add_child(_graph)


func _ready() -> void:
	if kind == SPEED:
		get_tree().scene_changed.connect(_forget)


## Loading a place is one long frame, which says nothing about how it runs.
func _forget() -> void:
	_frames.clear()
	_next = 0
	_settle = 1.5


static func size_of(which: String, whole: bool) -> Vector2:
	return _SIZES[which if whole else which + " small"]


func fit(area: Rect2, scale_by: float, whole: bool) -> void:
	position = area.position
	size = area.size
	k = scale_by
	full = whole
	_graph.visible = full
	queue_redraw()
	_graph.queue_redraw()


func screen_rect() -> Rect2:
	return Rect2(position, size) if is_visible_in_tree() else Rect2()


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	_settle = maxf(_settle - delta, 0.0)
	if kind == SPEED and _last > 0 and _settle <= 0.0:
		# Kept while hidden too, so the lowest speed is right when it opens.
		var took := float(now - _last) / 1000.0
		if _frames.size() < _KEEP:
			_frames.append(took)
		else:
			_frames[_next] = took
		_next = (_next + 1) % _KEEP
	_last = now
	if not is_visible_in_tree():
		return
	_text_wait -= delta
	if _text_wait <= 0.0:
		_text_wait = 0.25 if kind == SPEED else 0.1
		if kind == SPEED:
			_low = _lowest()
		queue_redraw()
	if not full:
		return
	if kind == SPEED:
		_graph_wait -= delta
		if _graph_wait <= 0.0:
			_graph_wait = 0.06
			_graph.queue_redraw()
		return
	_heading = _facing()
	if absf(_heading - _heading_drawn) > 0.4:
		_heading_drawn = _heading
		_graph.queue_redraw()


## The speed of the slowest one in a hundred of the last frames.
func _lowest() -> int:
	if _frames.is_empty():
		return 0
	var slow := _frames.duplicate()
	slow.sort()
	return int(round(1000.0 / maxf(slow[int(float(slow.size() - 1) * 0.99)], 0.01)))


func _draw() -> void:
	var tint: Color = _TINTS[kind]
	var area := Rect2(Vector2.ONE * k, size - Vector2.ONE * 2.0 * k)
	_ART.shape(self, area, 11.0 * k, Color(0.12, 0.15, 0.36, 0.8), Color(0.05, 0.06, 0.2, 0.84), Color(tint, 0.95), maxf(1.8 * k, 1.0))
	if kind == SPEED:
		_draw_speed()
	else:
		_draw_place()


func _put(words: String, x: float, y: float, px: float, room: float, ink := Color.WHITE, side := 0.0) -> void:
	_ART.fit(self, words, Vector2(x, y) * k, maxi(int(round(px * k)), 7), room * k, ink, side, _EDGE, maxi(int(round(px * 0.24 * k)), 2))


func _width(words: String, px: float) -> float:
	return ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(int(round(px * k)), 7)).x / k


# ---- Speed ----

## How long a frame has been taking, over the ones on the graph.
func _usual() -> float:
	var count := mini(_frames.size(), _SHOWN)
	var total := 0.0
	for index in count:
		total += _frames[posmod(_next - 1 - index, _frames.size())]
	return total / maxf(float(count), 1.0)


func _tint_of(fps: float) -> Color:
	return _GOOD if fps >= 55.0 else (_FAIR if fps >= 30.0 else _POOR)


func _draw_speed() -> void:
	var fps := int(Engine.get_frames_per_second())
	var top := 20.0 if full else 16.0
	var px := 25.0 if full else 18.0
	_put(str(fps), 12.0, top, px, 80.0, _tint_of(fps))
	var after := 12.0 + _width(str(fps), px) + 5.0
	_put("FPS", after, top + (3.0 if full else 1.0), 13.0, 34.0, _DIM)
	_put("Low %d" % _low if _low > 0 else "Low -", 102.0, top + 1.0, 14.0, 62.0, _tint_of(_low) if _low > 0 else _DIM)
	_draw_ping(top)
	if not full:
		return
	var video := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
	var rows: Array[Array] = [
		["Frame", "%.1f ms" % _usual() if not _frames.is_empty() else "-"],
		["Physics", "%.1f ms" % (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)],
		["Draws", _short(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))],
		["Objects", _short(int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))],
		["Triangles", _short(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))],
		["Video", "%d MB" % int(video)],
		["Nodes", _short(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))],
		["Contacts", _short(int(Performance.get_monitor(Performance.PHYSICS_3D_COLLISION_PAIRS)))],
	]
	for index in rows.size():
		var x := 12.0 if index % 2 == 0 else 137.0
		var y := 91.0 + floorf(index * 0.5) * 15.5
		_put(String(rows[index][0]), x, y, 13.0, 60.0, _DIM)
		_put(String(rows[index][1]), x + 111.0, y, 13.0, 60.0, Color.WHITE, 1.0)


## Four bars like a phone's, and the time it takes to reach the district and back.
func _draw_ping(y: float) -> void:
	var ms := ToonNet.ping_ms()
	var words := "Solo"
	var bars := 0
	var tint := _DIM
	if ms < -1:
		words = "Host"
		bars = 4
		tint = _GOOD
	elif ms >= 0:
		words = "%d ms" % ms
		bars = 4 if ms < 60 else (3 if ms < 120 else (2 if ms < 220 else 1))
		tint = _GOOD if ms < 120 else (_FAIR if ms < 220 else _POOR)
	for index in 4:
		var tall := 4.0 + float(index) * 3.0
		draw_rect(Rect2(Vector2(230.0 + float(index) * 5.0, y + 6.5 - tall) * k, Vector2(3.6, tall) * k), tint if index < bars else Color(_DIM, 0.3))
	_put(words, 225.0, y + 1.0, 13.0, 56.0, Color.WHITE, 1.0)


func _draw_graph() -> void:
	var area := Rect2(Vector2(12.0, 39.0) * k, Vector2(236.0, 39.0) * k)
	_graph.draw_rect(area, Color(0.0, 0.0, 0.06, 0.45))
	var count := mini(_frames.size(), _SHOWN)
	var worst := 0.0
	var recent := PackedFloat32Array()
	for index in count:
		var took := _frames[posmod(_next - count + index, _frames.size())]
		recent.append(took)
		worst = maxf(worst, took)
	# 60 frames a second always fits, and one long hitch can't flatten the rest.
	var most := clampf(worst * 1.1, 20.0, 60.0)
	var step := area.size.x / float(_SHOWN)
	for index in count:
		var took := recent[index]
		var tall := maxf(minf(took / most, 1.0) * area.size.y, 1.0)
		var left := area.end.x - float(count - index) * step
		_graph.draw_rect(Rect2(left, area.end.y - tall, maxf(step - 0.6 * k, 0.6), tall), Color(_tint_of(1000.0 / maxf(took, 0.01)), 0.9))
	for line: float in [60.0, 30.0]:
		var y := area.end.y - (1000.0 / line) / most * area.size.y
		if y > area.position.y + 2.0 * k:
			_graph.draw_line(Vector2(area.position.x, y), Vector2(area.end.x, y), Color(1.0, 1.0, 1.0, 0.45), maxf(k, 1.0))
			_ART.fit(_graph, str(int(line)), Vector2(area.position.x + 3.0 * k, y + 7.0 * k), maxi(int(11.0 * k), 7), 30.0 * k, Color.WHITE, 0.0, _EDGE, maxi(int(3.0 * k), 2))


static func _short(value: int) -> String:
	if value >= 1000000:
		return "%.1fM" % (float(value) / 1000000.0)
	if value >= 10000:
		return "%.0fk" % (float(value) / 1000.0)
	return str(value)


# ---- Position ----

func _draw_place() -> void:
	_read_place()
	var body := player_body()
	var there := body != null and body.is_inside_tree()
	var at := body.global_position if there else Vector3.ZERO
	if not full:
		_heading = _facing()
	var way := _WAYS[posmod(int(round(_heading / 45.0)), 8)] if there else "-"
	var values := PackedStringArray()
	for axis in 3:
		values.append("%.2f" % at[axis] if there else "-")
	if not full:
		_put(_title, 12.0, 15.0, 15.0, 186.0)
		_put("%s %d°" % [way, _degrees()] if there else "-", 248.0, 15.0, 14.0, 50.0, _TINTS[PLACE], 1.0)
		for axis in 3:
			var x := 12.0 + float(axis) * 80.0
			_put("XYZ"[axis], x, 35.0, 14.0, 12.0, _AXES[axis])
			_put(values[axis], x + 14.0, 35.0, 14.0, 62.0)
		return
	_draw_compass()
	_put("%s  %d°" % [way, _degrees()] if there else "-", 45.0, 95.0, 14.0, 74.0, _TINTS[PLACE], 0.5)
	_put(_title, 90.0, 18.0, 17.0, 160.0)
	_put(_hood, 90.0, 36.0, 13.0, 160.0, _DIM)
	for axis in 3:
		var y := 55.0 + float(axis) * 16.0
		_put("XYZ"[axis], 90.0, y, 14.0, 12.0, _AXES[axis])
		_put(values[axis], 106.0, y, 14.0, 74.0)
	_put("Speed", 248.0, 55.0, 13.0, 60.0, _DIM, 1.0)
	_put("%.1f" % body.velocity.length() if there else "-", 248.0, 74.0, 19.0, 60.0, Color.WHITE, 1.0)
	_put("District", 90.0, 106.0, 13.0, 50.0, _DIM)
	_put(ToonNet.district_name(), 248.0, 106.0, 13.0, 104.0, Color.WHITE, 1.0)


func _draw_compass() -> void:
	var hub := Vector2(45.0, 47.0) * k
	draw_circle(hub, 33.0 * k, _TINTS[PLACE], true, -1.0, true)
	draw_circle(hub, 30.5 * k, Color(0.07, 0.08, 0.24), true, -1.0, true)
	for index in 16:
		var out := Vector2.UP.rotated(TAU * float(index) / 16.0)
		if index % 4 != 0:
			draw_line(hub + out * 25.5 * k, hub + out * 28.5 * k, Color(_DIM, 0.6), maxf(k, 1.0), true)
	for index in 4:
		var out := Vector2.UP.rotated(TAU * float(index) / 4.0) * 23.0
		_put("NESW"[index], 45.0 + out.x, 47.0 + out.y, 13.0, 16.0, _POOR if index == 0 else Color.WHITE, 0.5)


func _draw_needle() -> void:
	if _body == null or not is_instance_valid(_body):
		return
	var hub := Vector2(45.0, 47.0) * k
	# Headings count to the left, the way the original game has them.
	var turn := -deg_to_rad(_heading)
	var arrow := PackedVector2Array()
	for point: Vector2 in [Vector2(0.0, -16.0), Vector2(8.5, 9.0), Vector2(0.0, 4.0), Vector2(-8.5, 9.0)]:
		arrow.append(hub + point.rotated(turn) * k)
	_graph.draw_colored_polygon(arrow, _ART.GOLD)
	arrow.append(arrow[0])
	_graph.draw_polyline(arrow, _EDGE, maxf(1.4 * k, 1.0), true)


func _degrees() -> int:
	return int(round(_heading))


## The names only change with the place, and a shop's name with the shop.
func _read_place() -> void:
	var scene := get_tree().current_scene
	var path := scene.scene_file_path if scene != null else ""
	if path == _path and not path.ends_with("shop_interior.tscn"):
		return
	_path = path
	var zone := int(_TITLES.zone_of(path))
	var titled: Dictionary = _TITLES.caption(path)
	var words := String(titled.get("text", "")).split("\n", false)
	var hood := words[0] if words.size() > 0 else ""
	if words.size() > 1:
		_title = words[1]
	elif zone != 0 and _LINKS.hood_of(zone) == zone:
		_title = "Playground"
	else:
		_title = path.get_file().get_basename().capitalize()
	_hood = hood if zone == 0 else ("Zone %d" % zone if hood == "" else "%s  %d" % [hood, zone])


func player_body() -> CharacterBody3D:
	if _body != null and is_instance_valid(_body):
		return _body
	_body = null
	_actor = null
	# There is no toon on a menu, and looking through everything is slow.
	var now := float(Time.get_ticks_msec()) / 1000.0
	if now < _look_wait:
		return null
	_look_wait = now + 0.5
	_body = _find_body(get_tree().root)
	return _body


func _find_body(node: Node) -> CharacterBody3D:
	if node is CharacterBody3D and node.name == "Player":
		return node as CharacterBody3D
	for child in node.get_children():
		var found := _find_body(child)
		if found != null:
			return found
	return null


## Which way the toon faces, in degrees. 0 is north and it grows to the left.
func _facing() -> float:
	var body := player_body()
	if body == null or not body.is_inside_tree():
		return 0.0
	if _actor == null or not is_instance_valid(_actor):
		_actor = _find_toon(body)
	if _actor == null:
		return 0.0
	var forward := _actor.global_basis.y
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return _heading
	return rad_to_deg(atan2(-forward.x, -forward.z))


func facing() -> float:
	return _facing()


func _find_toon(node: Node) -> Node3D:
	if node is ToonActor:
		return node as Node3D
	for child in node.get_children():
		var found := _find_toon(child)
		if found != null:
			return found
	return null
