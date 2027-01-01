extends Control

## Everything on the screen during a kart race: the progress road, the lap times, the map,
## the gag box, the place, the speedometer, and the big words. The race fills in the values
## and this draws them.

signal leave

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _G := preload("res://scenes/gui/game_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _BRIGHT := preload("res://scenes/gui/bright_card.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _ART := _G.ART
const _PLACES: Array[Color] = [Color(1.0, 0.72, 0.05), Color(0.45, 0.55, 0.72), Color(0.82, 0.48, 0.2), Color(0.3, 0.55, 0.9)]
## The dial is full at this number. A boost can go past it.
const _FAST := 120.0
const _DIAL_FROM := deg_to_rad(140.0)
const _DIAL_SWEEP := deg_to_rad(260.0)

var place := 1
var suffix := "st"
var photo := false
var lap := 1
var laps := 3
## Seconds for each lap that has begun.
var times: Array[float] = []
var speed := 0.0
var boosting := false
var gag: Texture2D
var spinning := false
var note := ""
var wrong := false
var body := Color.WHITE
var accent := Color.WHITE
## The middle of the road, seen from above.
var road := PackedVector2Array()
## Where every kart is on that road: at (Vector2) and tint. This toon's is the last.
var spots: Array[Dictionary] = []
## Every racer on the progress road: peer, along (0 to 1), style, tint, and mine.
var racers: Array[Dictionary] = []

var _faces: Node
var _out: _FORM.Push
var _words := ""
var _ink := Color.WHITE
var _big := 1.0
var _hold := 1.0
var _age := -1.0
var _time := 0.0
var _road_box := Rect2()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_faces = _FACES.new()
	add_child(_faces)
	_out = _FORM.Push.new("Leave Race", _G.LOOK.RED)
	_out.mouse_filter = Control.MOUSE_FILTER_STOP
	_out.pressed.connect(func() -> void: leave.emit())
	add_child(_out)


func chart(points: PackedVector3Array) -> void:
	road.clear()
	for point: Vector3 in points:
		road.append(Vector2(point.x, point.z))
	if road.is_empty():
		return
	road.append(road[0])
	_road_box = Rect2(road[0], Vector2.ZERO)
	for point: Vector2 in road:
		_road_box = _road_box.expand(point)


## Big words in the middle of the screen that fade by themselves.
func say(words: String, ink: Color, big := 1.0, hold := 1.6) -> void:
	_words = words
	_ink = ink
	_big = big
	_hold = hold
	_age = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _age >= 0.0:
		_age += delta
	var k := _G.step(self)
	var leave_area := Rect2(14.0 * k, 64.0 * k, 118.0 * k, 34.0 * k)
	leave_area.position += _UI.shift("race_leave", leave_area, size)
	_out.put(leave_area, int(16.0 * k))
	queue_redraw()


func _draw() -> void:
	if size.y < 2.0:
		return
	var k := _G.step(self)
	draw_set_transform(_UI.shift("race_road", Rect2(size.x * 0.5 - 314.0 * k, 10.0 * k, 628.0 * k, 80.0 * k), size))
	_draw_progress(k)
	draw_set_transform(_UI.shift("race_map", Rect2(size.x - 172.0 * k, 14.0 * k, 158.0 * k, 166.0 * k), size))
	_draw_map(k)
	draw_set_transform(_UI.shift("race_gag", Rect2(18.0 * k, size.y * 0.5 - 10.0 * k, 104.0 * k, 130.0 * k), size))
	_draw_gag(k)
	draw_set_transform(_UI.shift("race_speed", Rect2(size.x - 189.0 * k, size.y - 177.0 * k, 170.0 * k, 170.0 * k), size))
	_draw_dial(k)
	draw_set_transform(Vector2.ZERO)
	if photo:
		_ART.write(self, "Photo Finish!", Vector2(size.x * 0.5, size.y * 0.55), int(62.0 * k), size.x * 0.9, _G.LOOK.ORANGE, Color.WHITE, int(13.0 * k), 0.5, ToonGui.sign_font())
	else:
		draw_set_transform(_UI.shift("race_place", Rect2(12.0 * k, size.y - 140.0 * k, 160.0 * k, 130.0 * k), size))
		_draw_place(k)
		draw_set_transform(Vector2.ZERO)
	if wrong and fmod(_time, 0.5) < 0.3:
		_ART.write(self, "Wrong Way!", Vector2(size.x * 0.5, size.y * 0.32), int(60.0 * k), size.x * 0.9, Color(0.95, 0.12, 0.1), Color.WHITE, int(13.0 * k), 0.5, ToonGui.sign_font())
	if note != "":
		_draw_note(k)
	if _age >= 0.0 and not _G.shout(self, _words, "", _ink, Vector2(size.x * 0.5, size.y * 0.46), _age, _hold, k * _big):
		_age = -1.0


## The road across the top. Each lap ends at a checkered post, with its time underneath.
func _draw_progress(k: float) -> void:
	var tube := Rect2(size.x * 0.5 - 290.0 * k, 26.0 * k, 580.0 * k, 16.0 * k)
	_ART.shape(self, tube.grow(4.0 * k), 12.0 * k, Color.WHITE, Color(0.86, 0.9, 0.98), _ART.INK, 2.5 * k)
	_ART.blob(self, tube, 8.0 * k, Color(0.36, 0.38, 0.47), Color(0.46, 0.48, 0.57))
	var dash := tube.position.x + 10.0 * k
	while dash < tube.end.x - 18.0 * k:
		draw_line(Vector2(dash, tube.get_center().y), Vector2(dash + 9.0 * k, tube.get_center().y), Color(1.0, 0.95, 0.6, 0.85), 2.0 * k)
		dash += 20.0 * k
	var each := tube.size.x / float(maxi(laps, 1))
	for step: int in laps:
		_post(Vector2(tube.position.x + each * float(step + 1), tube.get_center().y), k)
		if step >= times.size():
			continue
		var now := step == times.size() - 1
		var tint := _G.LOOK.BLUE if now else _G.LOOK.GREEN
		var pill := Rect2(Vector2(tube.position.x + each * (float(step) + 0.5) - 52.0 * k, 62.0 * k), Vector2(104.0, 27.0) * k)
		_ART.shape(self, pill, 13.0 * k, tint.lightened(0.2), tint, _ART.INK, 2.0 * k)
		_ART.write(self, _clock(times[step]), pill.get_center(), int(18.0 * k), pill.size.x - 14.0 * k, Color.WHITE, _ART.INK, int(5.0 * k))
	for racer: Dictionary in racers:
		var mine := bool(racer["mine"])
		var radius := (24.0 if mine else 19.0) * k
		var hub := Vector2(lerpf(tube.position.x, tube.end.x, float(racer["along"])), tube.get_center().y)
		draw_circle(hub + Vector2(0.0, 2.5 * k), radius, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
		draw_circle(hub, radius, _ART.GOLD if mine else Color.WHITE, true, -1.0, true)
		draw_circle(hub, radius - 3.0 * k, _ART.INK, true, -1.0, true)
		draw_circle(hub, radius - 4.5 * k, racer["tint"], true, -1.0, true)
		# The friends list keeps its own pictures by number, so these stay clear of them.
		var face := _faces.call("face", 1000000000 + absi(int(racer["peer"])) % 1000000000, racer["style"], {}) as Texture2D
		if face != null:
			var side := radius * 1.9
			draw_texture_rect(face, Rect2(hub - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


func _post(at: Vector2, k: float) -> void:
	var cell := 5.0 * k
	draw_rect(Rect2(at - Vector2(cell + 1.5 * k, cell * 3.0 + 1.5 * k), Vector2(cell * 2.0 + 3.0 * k, cell * 6.0 + 3.0 * k)), _ART.INK)
	for row: int in 6:
		for column: int in 2:
			draw_rect(Rect2(at + Vector2((column - 1) * cell, (row - 3) * cell), Vector2.ONE * cell), Color.WHITE if (row + column) % 2 == 0 else _ART.INK)


func _draw_map(k: float) -> void:
	var card := Rect2(size.x - 172.0 * k, 14.0 * k, 158.0 * k, 158.0 * k)
	_ART.shape(self, card, 20.0 * k, Color(0.36, 0.75, 0.36, 0.88), Color(0.22, 0.6, 0.27, 0.88), Color.WHITE, 4.0 * k)
	var banner := Rect2(card.position + Vector2(20.0, 146.0) * k, Vector2(118.0, 34.0) * k)
	if road.size() > 2 and _road_box.size.length() > 0.1:
		var room := Rect2(card.position + Vector2(18.0, 16.0) * k, Vector2(122.0, 122.0) * k)
		var fit := minf(room.size.x / maxf(_road_box.size.x, 0.1), room.size.y / maxf(_road_box.size.y, 0.1))
		var into := Transform2D(0.0, Vector2.ONE * fit, 0.0, room.get_center() - _road_box.get_center() * fit)
		var line: PackedVector2Array = into * road
		draw_polyline(line, _ART.INK, 9.0 * k, true)
		draw_polyline(line, Color.WHITE, 5.5 * k, true)
		for index: int in spots.size():
			var at: Vector2 = into * (spots[index]["at"] as Vector2)
			var radius := (7.5 if index == spots.size() - 1 else 6.0) * k
			draw_circle(at, radius, _ART.INK, true, -1.0, true)
			draw_circle(at, radius - 1.4 * k, Color.WHITE, true, -1.0, true)
			draw_circle(at, radius - 2.8 * k, spots[index]["tint"], true, -1.0, true)
	_G.LOOK.banner(self, "Lap %d / %d" % [lap, laps], banner, _G.LOOK.BLUE, k)


func _draw_gag(k: float) -> void:
	var box := Rect2(18.0 * k, size.y * 0.5 - 10.0 * k, 104.0 * k, 104.0 * k)
	_ART.shape(self, Rect2(box.position + Vector2(0.0, 4.0 * k), box.size), 24.0 * k, Color(0.0, 0.0, 0.0, 0.3), Color(0.0, 0.0, 0.0, 0.3))
	_ART.shape(self, box, 24.0 * k, _ART.GOLD.lightened(0.3), _ART.GOLD.darkened(0.1), _ART.INK, 2.5 * k)
	_ART.shape(self, box.grow(-9.0 * k), 17.0 * k, Color(0.35, 0.68, 1.0), Color(0.16, 0.42, 0.85), _ART.INK, 2.0 * k)
	if gag == null:
		_ART.write(self, "?", box.get_center(), int(50.0 * k), box.size.x, Color(1.0, 1.0, 1.0, 0.35))
		return
	var side := 72.0 * k
	if not spinning:
		side *= 1.0 + 0.05 * sin(_time * 5.0)
	var art := gag.get_size()
	var fit := side / maxf(maxf(art.x, art.y), 1.0)
	draw_texture_rect(gag, Rect2(box.get_center() - art * fit * 0.5, art * fit), false)
	if not spinning:
		_G.hints(self, [[[_G.key("jump")], "Throw!"]], Vector2(box.position.x + 60.0 * k, box.end.y + 24.0 * k), 150.0 * k, k * 0.85)


func _draw_place(k: float) -> void:
	var tint := _PLACES[clampi(place, 1, 4) - 1]
	var at := Vector2(72.0 * k, size.y - 78.0 * k)
	_ART.write(self, str(place), at, int(120.0 * k), 160.0 * k, tint, Color.WHITE, int(20.0 * k), 0.5, ToonGui.sign_font())
	_ART.write(self, suffix, at + Vector2(66.0, -30.0) * k, int(40.0 * k), 90.0 * k, tint, Color.WHITE, int(11.0 * k), 0.5, ToonGui.sign_font())


## The speedometer, painted in the kart's own colors.
func _draw_dial(k: float) -> void:
	var hub := Vector2(size.x - 104.0 * k, size.y - 92.0 * k)
	var radius := 80.0 * k
	draw_circle(hub + Vector2(0.0, 5.0 * k), radius * 1.06, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
	draw_circle(hub, radius * 1.06, _ART.INK, true, -1.0, true)
	draw_circle(hub, radius * 1.02, body.lerp(Color.WHITE, 0.15), true, -1.0, true)
	draw_circle(hub, radius * 0.89, _ART.INK, true, -1.0, true)
	draw_circle(hub, radius * 0.86, Color.WHITE.lerp(accent, 0.18), true, -1.0, true)
	var full := clampf(speed / _FAST, 0.0, 1.0)
	draw_arc(hub, radius * 0.73, _DIAL_FROM, _DIAL_FROM + _DIAL_SWEEP, 48, Color(0.0, 0.0, 0.0, 0.13), radius * 0.15, true)
	if full > 0.01:
		var tint := _G.LOOK.GREEN.lerp(_G.LOOK.YELLOW, minf(full * 2.0, 1.0)) if full < 0.5 else _G.LOOK.YELLOW.lerp(_G.LOOK.RED, full * 2.0 - 1.0)
		draw_arc(hub, radius * 0.73, _DIAL_FROM, _DIAL_FROM + _DIAL_SWEEP * full, 48, tint, radius * 0.15, true)
	for tick: int in 13:
		var way := Vector2.from_angle(_DIAL_FROM + _DIAL_SWEEP * tick / 12.0)
		draw_line(hub + way * radius * (0.62 if tick % 3 == 0 else 0.7), hub + way * radius * 0.8, _ART.INK, (3.0 if tick % 3 == 0 else 1.6) * k, true)
	var shake := 0.025 * sin(_time * 60.0) if boosting else 0.0
	var way := Vector2.from_angle(_DIAL_FROM + _DIAL_SWEEP * full + shake)
	var side := way.orthogonal() * radius * 0.07
	draw_colored_polygon(PackedVector2Array([hub + way * radius * 0.68, hub + side, hub - way * radius * 0.12, hub - side]), Color(0.92, 0.16, 0.14))
	draw_circle(hub, radius * 0.12, _ART.INK, true, -1.0, true)
	draw_circle(hub, radius * 0.07, Color.WHITE, true, -1.0, true)
	var plate := Rect2(hub + Vector2(-31.0, 34.0) * k, Vector2(62.0, 34.0) * k)
	_ART.shape(self, plate, 12.0 * k, Color(0.2, 0.27, 0.62), Color(0.3, 0.39, 0.8), _ART.INK, 2.0 * k)
	_ART.write(self, str(int(speed)), plate.get_center(), int(27.0 * k), plate.size.x - 8.0 * k, Color(1.0, 0.93, 0.3), _ART.INK, int(6.0 * k))


func _draw_note(k: float) -> void:
	var px := int(21.0 * k)
	var wide := minf(_G.wide(note, px) + 60.0 * k, minf(620.0 * k, size.x - 330.0 * k))
	var tall := ToonGui.font().get_multiline_string_size(note, HORIZONTAL_ALIGNMENT_CENTER, wide - 44.0 * k, px).y
	var card := Rect2(size.x * 0.5 - wide * 0.5, 104.0 * k, wide, tall + 26.0 * k)
	_ART.card(self, card, 18.0 * k, _G.LOOK.BLUE, 4.0 * k)
	_BRIGHT.wrap(self, note, card.grow_individual(-20.0 * k, -10.0 * k, -20.0 * k, -10.0 * k), px, _ART.INK)


static func _clock(seconds: float) -> String:
	var hundredths := maxi(int(seconds * 100.0), 0)
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]
