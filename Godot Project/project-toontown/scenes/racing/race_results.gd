extends Control

## RaceEndPanels. The finishing order is on top. The lower part counts the tickets, then
## turns to a new record and to the experience the race gave. The exit button comes up once the
## tickets are counted.

signal closed

const _RULES := preload("res://scenes/racing/kart_rules.gd")
const _LEVELS := preload("res://scenes/activities/activity_levels.gd")
const _LEVEL_ART := preload("res://scenes/activities/level_art.gd")
const _TICKETS := preload("res://assets/gui/shticker/karts/tickets.png")
const _G := preload("res://scenes/gui/game_art.gd")
const _BRIGHT := preload("res://scenes/gui/bright_card.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _FACES := preload("res://scenes/friends/friend_faces.gd")
const _ART := _G.ART
const _TURN := 5.0
const _MONEY: PackedStringArray = ["Deposit", "Winnings", "Bonus"]
# Nobody is kept on a finished track for good.
const _PATIENCE := 90.0
const _MEDALS: Array[Color] = [Color(1.0, 0.76, 0.12), Color(0.66, 0.73, 0.84), Color(0.85, 0.53, 0.26), Color(0.42, 0.62, 0.92)]
const _WIDE := 860.0
const _ROW := 62.0

var _track := 0
var _kind := 0
var _racers := 1
var _result: Dictionary = {}
var _placed: Array[Dictionary] = []
var _exit: _FORM.Push
var _faces: Node
var _prize: Control
var _shown := -1
var _page_age := 0.0
var _age := 0.0
var _up := 0.0
var _count_time := 0.0
var _circuit := false
var _legs_left := 0
var _over := false
var _done := false
## Counted from when everyone is in. The points add up, then the lines trade places.
var _sum_age := 0.0


func setup(track: int, kind: int, racers: int, result: Dictionary) -> void:
	_track = track
	_kind = kind
	_racers = maxi(racers, 1)
	_result = result
	_circuit = kind == _RULES.CIRCUIT
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_faces = _FACES.new()
	add_child(_faces)
	_exit = _FORM.Push.new("Exit Race", _G.LOOK.GREEN)
	_exit.mouse_filter = MOUSE_FILTER_STOP
	_exit.visible = false
	_exit.pressed.connect(_close)
	add_child(_exit)
	_prize = Control.new()
	_prize.mouse_filter = MOUSE_FILTER_IGNORE
	_prize.draw.connect(_draw_badge)
	add_child(_prize)
	_start_count()
	_show_page(0)


func _start_count() -> void:
	_age = 0.0
	_count_time = 0.0
	for amount in _steps():
		if amount > 0:
			_count_time += 1.0


## Everyone is in, and there are more races to come.
func leg_over(legs_left: int) -> void:
	if _over:
		return
	_over = true
	_legs_left = legs_left
	if legs_left > 0:
		_exit.say("Next Race")


## setCircuitPlace. The lower part counts the tickets for the whole Grand Prix.
func circuit_over(rows: Array, mine: Dictionary) -> void:
	_over = true
	_done = true
	_result = mine
	for item in rows:
		var last: Dictionary = item
		for row in _placed:
			if int(row["peer"]) == int(last.get("peer", 0)):
				row["tickets"] = int(last.get("fee", 0)) + int(last.get("winnings", 0)) + int(last.get("bonus", 0))
				row["paid"] = 0.0
				row["final"] = int(last.get("place", 1))
	_exit.disabled = false
	_exit.say("Exit Race")
	_start_count()
	_shown = -1
	_show_page(0)


## One more kart is in. Everyone who has finished keeps their line, even when
## they have already left the track.
func place_racer(peer: int, place: int, racer_name: String, style: ToonStyle, seconds: float, tickets: int, points: Array, total: float, mine: bool) -> void:
	if place < 1 or place > _racers:
		return
	for row in _placed:
		if int(row["place"]) == place:
			return
	_placed.append({
		"peer": peer,
		"place": place,
		"name": racer_name,
		"style": style.to_dict() if style != null else {},
		"points": points,
		"total": total,
		"time": _time_text(seconds),
		"age": 0.0,
		"tickets": tickets,
		"qualified": seconds <= _RULES.qualifying(_track),
		"record": mine and int(_result.get("bonus", 0)) > 0,
		"mine": mine,
	})


func _process(delta: float) -> void:
	_age += delta
	_page_age += delta
	_up += delta
	if _over:
		_sum_age += delta
	for row in _placed:
		row["age"] = float(row["age"]) + delta
		if row.has("paid"):
			row["paid"] = float(row["paid"]) + delta
	var the_ready := _age >= maxf(_count_time, _TURN)
	if _circuit and not _done:
		the_ready = _over and _legs_left > 0 and _sum_age > 3.0
	_exit.visible = the_ready
	var turned := _age - maxf(_count_time, _TURN)
	if turned >= 0.0:
		_show_page(int(turned / _TURN) % _pages().size())
	if _age >= _PATIENCE and (not _circuit or _done):
		_close()
	var k := _step()
	var box := _box(k)
	_exit.put(Rect2(box.end.x - 196.0 * k, box.end.y - 66.0 * k, 168.0 * k, 46.0 * k), int(23.0 * k))
	_prize.position = Vector2(box.end.x - 186.0 * k, box.end.y - 196.0 * k)
	_prize.size = Vector2.ONE * 124.0 * k
	queue_redraw()


func _close() -> void:
	if _circuit and not _done:
		# The others may still be reading. Everyone goes on together.
		_exit.disabled = true
		_exit.say("Waiting...")
		closed.emit()
		return
	set_process(false)
	closed.emit()


func _circuit_spot(row: Dictionary) -> int:
	var spot := 0
	for other in _placed:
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
	for amount in points:
		total += int(amount)
	return total


func _steps() -> Array[int]:
	return [int(_result.get("fee", 0)), int(_result.get("winnings", 0)), int(_result.get("bonus", 0))]


## Page -2 is the tickets, -1 the new record, and 0 the experience.
func _pages() -> Array[int]:
	var pages: Array[int] = [-2]
	if int(_result.get("bonus", 0)) > 0 and not _done:
		pages.append(-1)
	if not (_result.get("experience", {}) as Dictionary).is_empty():
		pages.append(0)
	return pages


func _show_page(which: int) -> void:
	if which == _shown:
		return
	_shown = which
	_page_age = 0.0
	_prize.visible = _pages()[which] >= 0
	_prize.queue_redraw()


func _step() -> float:
	return minf(_G.step(self), get_viewport_rect().size.x * 0.97 / _WIDE)


func _box(k: float) -> Rect2:
	var tall := (330.0 + _ROW * _racers) * k
	var view := get_viewport_rect().size
	var in_place := 1.0 - pow(1.0 - clampf(_up / 0.4, 0.0, 1.0), 3.0)
	return Rect2((view.x - _WIDE * k) * 0.5, lerpf(-tall, (view.y - tall) * 0.5, in_place), _WIDE * k, tall)


func _draw() -> void:
	var k := _step()
	var box := _box(k)
	_BRIGHT.frame(self, box, "Grand Prix" if _circuit else "Race Results", _G.LOOK.BLUE, k)
	_ART.fit(self, _RULES.track_name(_track), box.position + Vector2(26.0, 29.0) * k, int(17.0 * k), 190.0 * k, _ART.INK, 0.0)
	if _circuit:
		_ART.write(self, "Points", box.position + Vector2(790.0, 29.0) * k, int(17.0 * k), 90.0 * k, _ART.INK)
	var top := box.position + Vector2(20.0, 68.0) * k
	for index: int in _racers:
		_draw_empty(Rect2(top + Vector2(0.0, _ROW * index * k), Vector2(_WIDE - 40.0, _ROW - 6.0) * k), index + 1, k)
	# The lines that move up are drawn over the ones they pass.
	var slid := smoothstep(2.0, 3.0, _sum_age) if _circuit else 0.0
	for row in _placed:
		var from := float(int(row["place"]) - 1)
		var at := lerpf(from, float(_circuit_spot(row)), slid) if _circuit else from
		_draw_row(row, Rect2(top + Vector2(0.0, _ROW * at * k), Vector2(_WIDE - 40.0, _ROW - 6.0) * k), slid, k)
	_draw_money(Rect2(box.position + Vector2(20.0, 78.0 + _ROW * _racers) * k, Vector2(_WIDE - 40.0, 236.0) * k), k)


func _draw_empty(area: Rect2, place: int, k: float) -> void:
	_ART.shape(self, area, 16.0 * k, Color(0.92, 0.9, 0.84), Color(0.88, 0.85, 0.78), Color(0.8, 0.76, 0.66), 2.0 * k)
	_ART.write(self, str(place), area.position + Vector2(34.0, 28.0) * k, int(26.0 * k), 40.0 * k, Color(0.62, 0.59, 0.53))
	_ART.write(self, "Still racing...", area.position + Vector2(118.0, 28.0) * k, int(18.0 * k), 220.0 * k, Color(0.62, 0.59, 0.53), Color.TRANSPARENT, 0, 0.0)


func _draw_row(row: Dictionary, area: Rect2, slid: float, k: float) -> void:
	var place := int(row["place"])
	if _circuit and slid > 0.5:
		place = int(row.get("final", _circuit_spot(row) + 1))
	var metal := _MEDALS[clampi(place, 1, 4) - 1]
	var mine := bool(row["mine"])
	_ART.shape(self, area, 16.0 * k, Color(1.0, 0.97, 0.74) if mine else Color.WHITE, Color(1.0, 0.9, 0.52) if mine else Color(0.93, 0.95, 1.0), metal.darkened(0.15), 3.0 * k)
	var middle := area.position.y + area.size.y * 0.5
	var hub := Vector2(area.position.x + 34.0 * k, middle)
	draw_circle(hub, 21.0 * k, metal.darkened(0.35), true, -1.0, true)
	draw_circle(hub, 18.5 * k, metal, true, -1.0, true)
	_ART.write(self, str(place), hub, int(26.0 * k), 34.0 * k, Color.WHITE, metal.darkened(0.65), int(6.0 * k))
	var face := _faces.call("face", 1000000000 + absi(int(row["peer"])) % 1000000000, row["style"], {}) as Texture2D
	if face != null:
		draw_texture_rect(face, Rect2(Vector2(area.position.x + 60.0 * k, middle - 26.0 * k), Vector2.ONE * 52.0 * k), false)
	_ART.fit(self, String(row["name"]), Vector2(area.position.x + 118.0 * k, middle), int(22.0 * k), 250.0 * k, _ART.INK, 0.0)
	# The time and the good news take turns for six seconds.
	var age := float(row["age"])
	var told := String(row["time"])
	var good := bool(row["qualified"])
	var news := false
	if age < 6.0 and int(age / 0.5) % 2 == 0:
		if bool(row["record"]) and (not good or int(age) % 2 == 1):
			told = "Record!"
			news = true
		elif good:
			told = "Qualified!"
			news = true
	_ART.write(self, told, Vector2(area.position.x + 456.0 * k, middle), int(22.0 * k), 150.0 * k, _G.LOOK.GREEN.darkened(0.25) if good or news else _ART.INK)
	var won := "Did Not Qualify"
	var since := float(row["paid"]) if row.has("paid") else age
	if row.has("paid") or good:
		won = "%d Tickets" % int(clampf(since / 2.0, 0.0, 1.0) * float(row["tickets"]))
	_ART.write(self, won, Vector2(area.position.x + 556.0 * k, middle), int(20.0 * k), 150.0 * k, _ART.INK if won != "Did Not Qualify" else _G.LOOK.RED.darkened(0.15), Color.TRANSPARENT, 0, 0.0)
	var points: Array = row["points"]
	if not _circuit or points.is_empty():
		return
	# circuitFinished. The new points run into the total, then the lines trade places.
	var fresh := int(points[points.size() - 1])
	var added := clampf(_sum_age - 1.0, 0.0, 1.0)
	var sum := _sum(points) - fresh + int(added * float(fresh))
	var plate := Rect2(Vector2(area.position.x + 742.0 * k, middle - 17.0 * k), Vector2(56.0, 34.0) * k)
	_ART.shape(self, plate, 11.0 * k, Color(0.2, 0.27, 0.62), Color(0.3, 0.39, 0.8), _ART.INK, 2.0 * k)
	_ART.write(self, str(sum), plate.get_center(), int(23.0 * k), 50.0 * k, Color(1.0, 0.93, 0.3), _ART.INK, int(5.0 * k))
	if added < 1.0:
		_ART.write(self, "+%d" % (fresh - int(added * float(fresh))), Vector2(area.position.x + 718.0 * k, middle), int(21.0 * k), 50.0 * k, _G.LOOK.RED)


func _draw_money(area: Rect2, k: float) -> void:
	var page := _pages()[maxi(_shown, 0)]
	_ART.shape(self, area, 16.0 * k, Color(0.88, 0.95, 1.0), Color(0.76, 0.88, 1.0), _G.LOOK.BLUE, 3.0 * k)
	var title := "Tickets" if page == -2 else ("New Record!" if page == -1 else "Experience")
	_G.LOOK.banner(self, title, Rect2(area.position + Vector2(area.size.x * 0.5 - 120.0 * k, 10.0 * k), Vector2(240.0, 34.0) * k), _G.LOOK.ORANGE if page == -2 else _G.LOOK.PINK, k)
	if page == 0:
		_prize.queue_redraw()
		_draw_experience(area, k)
		return
	if page < 0:
		var art := _TICKETS.get_size()
		var fit := 128.0 * k / maxf(art.x, art.y)
		draw_texture_rect(_TICKETS, Rect2(Vector2(area.end.x - 104.0 * k, area.position.y + 104.0 * k) - art * fit * 0.5, art * fit), false)
	if page != -2:
		var bonus := int(_result.get("bonus", 0))
		var period := maxi(_RULES.PERIOD_BONUS.find(bonus), 0)
		var words := "You have set a new %s record for %s! Your bonus is %d tickets." % [_RULES.PERIOD_NAMES[period], _RULES.track_name(_track), bonus]
		_BRIGHT.wrap(self, words, Rect2(area.position + Vector2(30.0, 54.0) * k, Vector2(570.0, 160.0) * k), int(25.0 * k), _ART.INK)
		return
	# Each amount runs up for a second, and the total follows it.
	var left := _age
	var total := 0
	var steps := _steps()
	for index: int in steps.size():
		var count := 0
		var busy := false
		if steps[index] > 0:
			count = int(clampf(left, 0.0, 1.0) * float(steps[index]))
			busy = left > 0.0 and left < 1.0
			left -= 1.0
		total += count
		_money_line(_MONEY[index], count, Rect2(area.position + Vector2(30.0, 54.0 + 38.0 * index) * k, Vector2(570.0, 34.0) * k), busy, k)
	var sum := Rect2(area.position + Vector2(30.0, 174.0) * k, Vector2(570.0, 48.0) * k)
	_ART.shape(self, sum, 14.0 * k, _ART.GOLD.lightened(0.35), _ART.GOLD, _ART.INK, 2.0 * k)
	_ART.write(self, "Grand Prix Total" if _done and _circuit else "Race Total", sum.position + Vector2(20.0, 24.0) * k, int(26.0 * k), 340.0 * k, _ART.INK, Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, str(total), sum.position + Vector2(550.0, 24.0) * k, int(30.0 * k), 160.0 * k, _ART.INK, Color.TRANSPARENT, 0, 1.0)


func _money_line(words: String, amount: int, area: Rect2, busy: bool, k: float) -> void:
	_ART.shape(self, area, 11.0 * k, Color.WHITE, Color(0.95, 0.97, 1.0))
	var ink := _G.LOOK.RED if busy else _ART.INK
	_ART.write(self, words, area.position + Vector2(20.0, 17.0) * k, int(22.0 * k), 300.0 * k, ink, Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, str(amount), area.position + Vector2(550.0, 17.0) * k, int(23.0 * k), 160.0 * k, ink, Color.TRANSPARENT, 0, 1.0)


func _draw_badge() -> void:
	var gained: Dictionary = _result.get("experience", {})
	if not gained.is_empty():
		_LEVEL_ART.badge(_prize, _LEVELS.RACING, _LEVELS.level_at(_points_now()), _prize.size * 0.5, _prize.size.y * 0.42)


## The bar starts to fill as soon as its page comes round.
func _points_now() -> int:
	var gained: Dictionary = _result.get("experience", {})
	return int(lerpf(float(gained["before"]), float(gained["after"]), clampf((_page_age - 0.5) / 1.6, 0.0, 1.0)))


func _draw_experience(area: Rect2, k: float) -> void:
	var gained: Dictionary = _result["experience"]
	var lines: Array = gained["lines"]
	var y := area.position.y + 62.0 * k
	for line: Array in lines:
		_ART.write(self, String(line[0]), Vector2(area.position.x + 50.0 * k, y), int(20.0 * k), 380.0 * k, _ART.INK, Color.TRANSPARENT, 0, 0.0)
		_ART.write(self, "+%d" % line[1], Vector2(area.position.x + 580.0 * k, y), int(21.0 * k), 120.0 * k, _ART.INK, Color.TRANSPARENT, 0, 1.0)
		y += 26.0 * k
	var points := _points_now()
	var up := bool(gained["up"]) and points >= _LEVELS.need(int(gained["level"]))
	var words := _LEVELS.up_words(gained) if up else "Racing level %d" % _LEVELS.level_at(points)
	_ART.write(self, words, area.position + Vector2(50.0, 182.0) * k, int(22.0 * k), 330.0 * k, _G.LOOK.ORANGE.darkened(0.25) if up else _ART.INK, Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, _LEVEL_ART.bar_words(points), area.position + Vector2(580.0, 182.0) * k, int(17.0 * k), 250.0 * k, Color(_ART.INK, 0.8), Color.TRANSPARENT, 0, 1.0)
	_LEVEL_ART.bar(self, _LEVELS.RACING, points, Rect2(area.position + Vector2(50.0, 202.0) * k, Vector2(530.0, 16.0) * k))


func _time_text(seconds: float) -> String:
	var hundredths := maxi(int(seconds * 100.0), 0)
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]
