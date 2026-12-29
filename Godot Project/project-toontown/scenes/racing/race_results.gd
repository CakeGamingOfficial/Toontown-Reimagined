extends Control

## RaceEndPanels. The finishing order is the top card. The lower one counts the
## tickets, then turns to a new record and to each trophy that was won. The exit
## button comes up once the tickets are counted.

signal closed

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _RULES := preload("res://scenes/racing/kart_rules.gd")
const _TROPHY := preload("res://scenes/racing/race_trophy.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _SHEET := preload("res://scenes/shticker/book_sheet.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _BLUE := Color(0.22, 0.6, 0.96)
const _RED := Color(0.86, 0.16, 0.16)
const _GOOD := Color(0.12, 0.56, 0.2)
const _TURN := 5.0
const _MONEY: PackedStringArray = ["Deposit", "Winnings", "Bonus"]
# Nobody is kept on a finished track for good.
const _PATIENCE := 90.0
## The cards, measured in half screens from the middle.
const _TOP := Rect2(-1.0, -0.88, 2.0, 0.86)
const _LOW := Rect2(-1.0, 0.07, 2.0, 0.68)
const _ROW := 0.17
const _FIRST := -0.655

var _track := 0
var _kind := 0
var _result: Dictionary = {}
var _rows: Array[Dictionary] = []
var _placed: Array[Dictionary] = []
var _faces: _FACES
var _exit: Button
var _shown := 0
var _age := 0.0
var _count_time := 0.0
var _circuit := false
var _legs_left := 0
var _over := false
var _done := false
## Counted from when everyone is in. The points add up, then the lines trade places.
var _sum_age := 0.0
var _unit := 1.0
var _hub := Vector2.ZERO


func setup(track: int, kind: int, racers: int, result: Dictionary) -> void:
	_track = track
	_kind = kind
	_result = result
	_circuit = kind == _RULES.CIRCUIT
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for index: int in maxi(racers, 1):
		_rows.append({})
	_faces = _FACES.new()
	add_child(_faces)
	_exit = Button.new()
	_exit.text = "Exit Race"
	_exit.focus_mode = FOCUS_NONE
	_exit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_exit.visible = false
	_GUI.button_sounds(_exit)
	_exit.pressed.connect(_close)
	add_child(_exit)
	resized.connect(_fit)
	_fit()
	_start_count()


func _start_count() -> void:
	_age = 0.0
	_count_time = 0.0
	for amount: int in _steps():
		if amount > 0:
			_count_time += 1.0


## Everyone is in, and there are more races to come.
func leg_over(legs_left: int) -> void:
	if _over:
		return
	_over = true
	_legs_left = legs_left
	if legs_left > 0:
		_exit.text = "Next Race"


## setCircuitPlace. The lower card counts the tickets for the whole Grand Prix.
func circuit_over(rows: Array, mine: Dictionary) -> void:
	_over = true
	_done = true
	_result = mine
	_exit.text = "Exit Race"
	for item: Variant in rows:
		var last: Dictionary = item
		for row: Dictionary in _placed:
			if int(row["peer"]) == int(last.get("peer", 0)):
				row["tickets"] = int(last.get("fee", 0)) + int(last.get("winnings", 0)) + int(last.get("bonus", 0))
				row["paid"] = 0.0
				row["final"] = int(last.get("place", 1))
	_start_count()
	_shown = 0


## One more kart is in. Everyone who has finished keeps their line, even when
## they have already left the track.
func place_racer(peer: int, place: int, racer_name: String, style: ToonStyle, seconds: float, tickets: int, points: Array, total: float, mine: bool) -> void:
	if place < 1 or place > _rows.size():
		return
	var row := _rows[place - 1]
	if row.has("time"):
		return
	row["peer"] = peer
	row["points"] = points
	row["total"] = total
	row["place"] = place
	row["name"] = racer_name
	row["time"] = _RULES.clock(seconds)
	row["age"] = 0.0
	row["tickets"] = tickets
	row["qualified"] = seconds <= _RULES.qualifying(_track)
	row["record"] = mine and int(_result.get("bonus", 0)) > 0
	row["mine"] = mine
	row["style"] = style.to_dict() if style != null else {}
	_placed.append(row)


func _process(delta: float) -> void:
	_age += delta
	if _over:
		_sum_age += delta
	for row: Dictionary in _placed:
		row["age"] = float(row["age"]) + delta
		if row.has("paid"):
			row["paid"] = float(row["paid"]) + delta
	var the_ready := _age >= maxf(_count_time, _TURN)
	if _circuit and not _done:
		the_ready = _over and _legs_left > 0 and _sum_age > 3.0
	_exit.visible = the_ready
	var turned := _age - maxf(_count_time, _TURN)
	_shown = int(turned / _TURN) % _pages().size() if turned >= 0.0 else 0
	if _age >= _PATIENCE and (not _circuit or _done):
		_close()
	queue_redraw()


func _close() -> void:
	if _circuit and not _done:
		# The others may still be reading. Everyone goes on together.
		_exit.disabled = true
		_exit.text = "Waiting for others..."
		closed.emit()
		return
	set_process(false)
	closed.emit()


func _fit() -> void:
	_unit = maxf(minf(size.y * 0.5, size.x / 2.12), 1.0)
	_hub = size * 0.5
	_exit.theme = _FORM.dress(_FORM.GREEN, _px(0.062))
	_exit.size = Vector2(0.72, 0.13) * _unit
	_exit.position = _spot(-0.36, 0.81)


func _px(tall: float) -> int:
	return maxi(roundi(tall * _unit), 1)


func _spot(x: float, y: float) -> Vector2:
	return _hub + Vector2(x, y) * _unit


func _box(area: Rect2) -> Rect2:
	return Rect2(_spot(area.position.x, area.position.y), area.size * _unit)


func _word(words: String, x: float, y: float, tall: float, room: float, ink := _FORM.INK, side := 0.5) -> void:
	_ART.fit(self, words, _spot(x, y), _px(tall), room * _unit, ink, side)


func _draw() -> void:
	var title: Color = _SHEET.GOLD if _circuit else _BLUE
	_ART.card(self, _box(_TOP), 0.06 * _unit, title, 0.022 * _unit)
	_FORM.ribbon(self, _RULES.track_name(_track), _spot(0.0, _TOP.position.y), _px(0.082), _RED)
	if _circuit:
		_word("Points", 0.86, -0.765, 0.042, 0.3, _FORM.INK.lightened(0.25))
	for index: int in _rows.size():
		_draw_row(index)
	_ART.card(self, _box(_LOW), 0.06 * _unit, _FORM.GREEN, 0.022 * _unit)
	var page := _pages()[clampi(_shown, 0, _pages().size() - 1)]
	if page == -2:
		_draw_money()
	else:
		_draw_prize(page)


## The time and the good news take turns for six seconds.
func _draw_row(index: int) -> void:
	var row := _rows[index]
	var number := index + 1
	var y := _FIRST + float(index) * _ROW
	if not row.has("time"):
		_ART.shape(self, _box(Rect2(-0.95, y - 0.072, 1.9, 0.144)), 0.035 * _unit, Color(0.4, 0.4, 0.5, 0.12), Color(0.4, 0.4, 0.5, 0.18))
		_medal(number, -0.85, y, 0.45)
		_word("Still racing...", -0.52, y, 0.052, 1.0, Color(0.45, 0.45, 0.55), 0.0)
		return
	var fresh := 0
	var before := 0
	var added := 0.0
	var points: Array = row["points"]
	var counts := _circuit and not points.is_empty()
	if counts:
		# circuitFinished. The new points run into the total, then the lines slide
		# to where the totals put them.
		fresh = int(points[points.size() - 1])
		before = _sum(points) - fresh
		added = clampf(_sum_age - 1.0, 0.0, 1.0)
		var slid := smoothstep(2.0, 3.0, _sum_age)
		var to := _circuit_spot(row)
		y += (float(to) - float(index)) * slid * _ROW
		if slid > 0.5:
			number = int(row.get("final", to + 1))
	var age := float(row["age"])
	# A line slides in from the side when its kart comes home.
	var late := 1.0 - smoothstep(0.0, 0.35, age)
	var x := late * 0.35
	var tint := Color(1.0, 0.86, 0.35) if bool(row["mine"]) else Color(0.72, 0.86, 1.0)
	_ART.shape(self, _box(Rect2(-0.95 + x, y - 0.072, 1.9 - x, 0.144)), 0.035 * _unit, tint.lightened(0.55), tint, tint.darkened(0.25), maxf(0.006 * _unit, 1.0))
	_medal(number, -0.85 + x, y, 1.0)
	# A picture is ready a moment after it is asked for. The friends list keeps its
	# own pictures by number, so these stay clear of them.
	var style: Dictionary = row["style"]
	if row.get("face") == null and not style.is_empty():
		row["face"] = _faces.face(1000000000 + absi(int(row["peer"])) % 1000000000, style, {})
	var face := row.get("face") as Texture2D
	if face != null:
		draw_texture_rect(face, Rect2(_spot(-0.76 + x, y - 0.075), Vector2.ONE * 0.15 * _unit), false)
	_word(String(row["name"]), -0.58 + x, y, 0.058, 0.56, _FORM.INK, 0.0)
	var time := String(row["time"])
	var ink := _FORM.INK
	if age < 6.0 and int(age / 0.5) % 2 == 0:
		if bool(row["record"]) and int(age) % 2 == 1:
			time = "Record!"
			ink = _RED
		elif bool(row["qualified"]):
			time = "Qualified!"
			ink = _GOOD
	_word(time, 0.17, y, 0.064, 0.32, ink)
	var right := 0.68 if counts else 0.91
	if row.has("paid") or bool(row["qualified"]):
		var run := float(row["paid"]) if row.has("paid") else age
		_word("%d Tickets" % int(clampf(run / 2.0, 0.0, 1.0) * float(row["tickets"])), right, y, 0.048 if counts else 0.054, 0.33 if counts else 0.52, _FORM.INK, 1.0)
	else:
		_word("Did not qualify", right, y, 0.044, 0.33 if counts else 0.52, Color(0.42, 0.42, 0.5), 1.0)
	if counts:
		_word(str(before + int(added * float(fresh))), 0.81, y, 0.07, 0.12)
		if added < 1.0:
			_word("+%d" % (fresh - int(added * float(fresh))), 0.905, y, 0.05, 0.09, _GOOD)


func _medal(number: int, x: float, y: float, strength: float) -> void:
	var metals: Array[Color] = [_SHEET.GOLD, _SHEET.SILVER, _SHEET.BRONZE, Color(0.62, 0.8, 1.0)]
	var metal := metals[clampi(number - 1, 0, 3)]
	draw_circle(_spot(x, y), 0.062 * _unit, Color(metal.darkened(0.35), strength), true, -1.0, true)
	draw_circle(_spot(x, y), 0.052 * _unit, Color(metal.lightened(0.2), strength), true, -1.0, true)
	_word(str(number), x, y, 0.075, 0.1, Color(_FORM.INK, strength))


func _circuit_spot(row: Dictionary) -> int:
	var spot := 0
	for other: Dictionary in _placed:
		if int(other["peer"]) == int(row["peer"]):
			continue
		var mine := _sum(row["points"])
		var theirs := _sum(other["points"])
		var ahead := float(other["total"]) - float(row["total"])
		if theirs > mine or (theirs == mine and (ahead < 0.0 or (ahead == 0.0 and int(other["place"]) < int(row["place"])))):
			spot += 1
	return spot


func _sum(points: Array) -> int:
	var total := 0
	for amount: Variant in points:
		total += int(amount)
	return total


func _steps() -> Array[int]:
	return [int(_result.get("fee", 0)), int(_result.get("winnings", 0)), int(_result.get("bonus", 0))]


## Page -2 is the tickets, -1 the new record, and the rest are trophies.
func _pages() -> Array[int]:
	var pages: Array[int] = [-2]
	if int(_result.get("bonus", 0)) > 0 and not _done:
		pages.append(-1)
	for index: int in _result.get("trophies", PackedInt32Array()):
		pages.append(index)
	return pages


## Each amount runs up for a second, and the total follows it.
func _draw_money() -> void:
	_FORM.ribbon(self, "Grand Prix Tickets" if _done else "Your Tickets", _spot(0.0, _LOW.position.y), _px(0.07), _FORM.GREEN.darkened(0.15))
	var left := _age
	var total := 0
	var steps := _steps()
	for index: int in steps.size():
		var y := _LOW.position.y + 0.17 + float(index) * 0.1
		var shown := 0
		var busy := false
		if steps[index] > 0:
			shown = int(clampf(left, 0.0, 1.0) * float(steps[index]))
			busy = left > 0.0 and left < 1.0
			left -= 1.0
		total += shown
		_word(_MONEY[index], -0.82, y, 0.07, 0.5, _FORM.INK, 0.0)
		_word(str(shown), 0.2, y, 0.07, 0.4, _GOOD if busy else _FORM.INK, 1.0)
	var line := _LOW.position.y + 0.435
	draw_line(_spot(-0.84, line), _spot(0.22, line), Color(_FORM.INK, 0.4), maxf(0.006 * _unit, 1.0), true)
	_word("Grand Prix Total" if _done else "Race Total", -0.82, line + 0.095, 0.085, 0.7, _FORM.INK, 0.0)
	_word(str(total), 0.2, line + 0.095, 0.105, 0.42, _RED, 1.0)
	_draw_tickets()


## Two crossed tickets, each with a star between its torn ends.
func _draw_tickets() -> void:
	var hub := _spot(0.6, _LOW.position.y + 0.36)
	for back: bool in [true, false]:
		var gold := _SHEET.GOLD.darkened(0.12) if back else _SHEET.GOLD
		draw_set_transform(hub + Vector2(0.0, -0.035 if back else 0.035) * _unit, 0.42 if back else -0.28, Vector2.ONE)
		var half := Vector2(0.21, 0.1) * _unit
		var edge := PackedVector2Array([-half, Vector2(half.x, -half.y)])
		for step: int in range(1, 10):
			edge.append(Vector2(half.x - (0.022 * _unit if step % 2 == 1 else 0.0), lerpf(-half.y, half.y, float(step) / 10.0)))
		edge.append(half)
		edge.append(Vector2(-half.x, half.y))
		for step: int in range(9, 0, -1):
			edge.append(Vector2(-half.x + (0.022 * _unit if step % 2 == 1 else 0.0), lerpf(-half.y, half.y, float(step) / 10.0)))
		draw_colored_polygon(edge, gold)
		edge.append(edge[0])
		draw_polyline(edge, gold.darkened(0.45), maxf(0.009 * _unit, 1.0), true)
		draw_rect(Rect2(-half * Vector2(0.76, 0.74), half * Vector2(1.52, 1.48)), gold.lightened(0.45), false, maxf(0.008 * _unit, 1.0))
		_SHEET.star(self, Vector2.ZERO, 0.058 * _unit, Color(1.0, 0.95, 0.7))
	draw_set_transform(Vector2.ZERO)


func _draw_prize(page: int) -> void:
	var words := _RULES.trophy_text(page) if page >= 0 else ""
	if page < 0:
		var bonus := int(_result.get("bonus", 0))
		var period := maxi(_RULES.PERIOD_BONUS.find(bonus), 0)
		words = "You have set a new %s record for %s! Your bonus is %d tickets." % [_RULES.PERIOD_NAMES[period], _RULES.track_name(_track), bonus]
	_FORM.ribbon(self, "New Trophy!" if page >= 0 else "New Record!", _spot(0.0, _LOW.position.y), _px(0.07), _SHEET.GOLD.darkened(0.1))
	_SHEET.prose(self, words, _box(Rect2(-0.86, _LOW.position.y + 0.12, 1.12, 0.5)), _px(0.085))
	if page >= 0:
		_TROPHY.paint(self, _box(Rect2(0.36, _LOW.position.y + 0.12, 0.5, 0.5)), page)
	else:
		_draw_tickets()
