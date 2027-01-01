extends "res://scenes/shticker/book_sheet.gd"

## EventsPage. The calendar shows a month of holidays, and everything on the day that is
## chosen. Hosting shows the player's own party and who is coming, and changes it.
## Invitations lists every party the player can go to, and answers the host.

## The book sends the toon there.
signal go_to(hood: int)

const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _PARTY := preload("res://scenes/parties/toon_party.gd")
const _BOOK := preload("res://scenes/parties/party_book.gd")
const _HALL := preload("res://scenes/parties/party_hall.gd")
const _SHOP := preload("res://scenes/parties/party_shop.gd")
const _WINDOW := preload("res://scenes/parties/party_window.gd")
const _CORAL := Color(0.95, 0.55, 0.35)
const _VIOLET := Color(0.68, 0.5, 0.95)
const _TEAL := Color(0.25, 0.7, 0.62)
const _PARTY_ZONE := 18000
const _MONTHS: PackedStringArray = [
	"", "January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December",
]
const _WEEKDAYS: PackedStringArray = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
const _WHOLE_DAYS: PackedStringArray = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
const _FILTERS: PackedStringArray = ["Show All", "Only Holidays", "Only Parties"]
const _DAYS_IN: PackedInt32Array = [0, 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const _ONLY_HOLIDAYS := 1
const _ONLY_PARTIES := 2
const _MINE := "Your party!"
const _MOST := 40
const _ANSWERS: PackedStringArray = ["No answer yet", "Coming!", "Can't come"]

var _left := FORM.Arrow.new()
var _right := FORM.Arrow.new()
var _heading: Sketch
var _days: Array[Tile] = []
## The date on each tile.
var _dates: Array[Vector3i] = []
var _week: Sketch
var _day_facts: Sketch
var _clock: Sketch
var _filter_button := FORM.Push.new("", _CORAL)
var _today_button := FORM.Push.new("Today", FORM.BLUE)
var _filter := 0
var _shown := Vector2i.ZERO
var _today := Vector3i.ZERO
var _picked := Vector3i.ZERO
var _tick := 0.0
var _colon := true
var _host_card: Sketch
var _visit_own := FORM.Push.new("Go to My Party", FORM.GREEN)
var _begin := FORM.Push.new("Start It Now", FORM.YELLOW)
var _door := FORM.Push.new("", FORM.BLUE)
var _cancel := FORM.Push.new("Cancel Party", FORM.RED)
var _sure := false
var _guest_card: Sketch
var _guest_list := Shelf.new()
var _guests := Shelf.new()
var _invited: Array[Dictionary] = []
var _chosen := ""
var _yes := FORM.Push.new("I'm Coming", FORM.GREEN)
var _no := FORM.Push.new("Can't Come", FORM.RED)
var _party_facts: Sketch
var _go := FORM.Push.new("Go to Party", FORM.GREEN)
var _none: Sketch


static func tab_icon() -> Texture2D:
	return load("res://assets/gui/shticker/pages/events.png")


func _init() -> void:
	build("Events", [
		["Calendar", FORM.icon("calendar"), _CORAL, "Calendar"],
		["Hosting", FORM.icon("party"), _VIOLET, "My Party"],
		["Invitations", FORM.icon("letter"), _TEAL, "Party Invitations"],
	])
	_read_today()
	_picked = _today
	_shown = Vector2i(_today.x, _today.y)
	_build_calendar()
	_build_parties()


func _build_calendar() -> void:
	_heading = _add(0, _draw_heading)
	_left.left = true
	for arrow: FORM.Arrow in [_left, _right]:
		arrow.tint = _CORAL
		sheets[0].add_child(arrow)
	_left.tooltip_text = "The month before"
	_right.tooltip_text = "The next month"
	_left.pressed.connect(_step_month.bind(-1))
	_right.pressed.connect(_step_month.bind(1))
	_week = _add(0, _draw_week)
	for at: int in 42:
		var tile := Tile.new(_CORAL, _draw_day, at)
		tile.pressed.connect(_pick.bind(at))
		sheets[0].add_child(tile)
		_days.append(tile)
		_dates.append(Vector3i.ZERO)
	_day_facts = _add(0, _draw_day_facts)
	_clock = _add(0, _draw_clock)
	_filter_button.tooltip_text = "Choose what the calendar shows"
	_filter_button.pressed.connect(func() -> void:
		_filter = (_filter + 1) % _FILTERS.size()
		fill()
	)
	sheets[0].add_child(_filter_button)
	_today_button.pressed.connect(func() -> void:
		_picked = _today
		_shown = Vector2i(_today.x, _today.y)
		fill()
	)
	sheets[0].add_child(_today_button)


func _build_parties() -> void:
	_host_card = _add(1, _draw_host)
	_guest_card = _add(1, _draw_guests)
	_visit_own.pressed.connect(func() -> void: _travel(_BOOK.mine()))
	_begin.pressed.connect(func() -> void: _BOOK.send("begin"))
	_door.pressed.connect(func() -> void: _BOOK.send("public", {"on": not bool(_BOOK.mine().get("public", true))}))
	_cancel.pressed.connect(func() -> void:
		if _sure:
			_BOOK.send("cancel")
		_sure = not _sure
		fill())
	for press: FORM.Push in [_visit_own, _begin, _door, _cancel]:
		sheets[1].add_child(press)
	sheets[1].add_child(_guest_list)
	for at: int in _SHOP.GUESTS:
		var tile := Tile.new(_VIOLET, _draw_guest, at)
		tile.mouse_filter = MOUSE_FILTER_PASS
		_guest_list.add(tile)
	sheets[2].add_child(_guests)
	for at: int in _MOST:
		var tile := Tile.new(_TEAL, _draw_invite, at)
		tile.pressed.connect(func() -> void:
			_chosen = _SHOP.key_of(_invited[at])
			fill()
		)
		_guests.add(tile)
	_party_facts = _add(2, _draw_party)
	_none = _add(2, _draw_none)
	_go.pressed.connect(func() -> void: _travel(_pick_of()))
	_yes.pressed.connect(_reply.bind(true))
	_no.pressed.connect(_reply.bind(false))
	for press: FORM.Push in [_go, _yes, _no]:
		sheets[2].add_child(press)


func _add(sheet: int, how: Callable) -> Sketch:
	var made := Sketch.new(how)
	sheets[sheet].add_child(made)
	return made


func seat() -> void:
	var left := room.size.x * 0.68
	var head := px * 2.4
	var week := px * 1.4
	_left.put(Rect2(room.position.x + 4.0, room.position.y, head, head), px)
	_right.put(Rect2(room.position.x + left - head - 8.0, room.position.y, head, head), px)
	_heading.put(Rect2(room.position.x + head + 8.0, room.position.y, left - head * 2.0 - 20.0, head))
	_week.put(Rect2(room.position.x, room.position.y + head, left, week))
	var cell := Vector2(left / 7.0, (room.size.y - head - week) / 6.0)
	for tile: Tile in _days:
		tile.put(Rect2(room.position + Vector2(float(tile.at % 7) * cell.x, head + week + floorf(float(tile.at) / 7.0) * cell.y), cell - Vector2(3.0, 3.0)), px)
	var x := room.position.x + left + 4.0
	var wide := room.size.x - left - 4.0
	var button := px * 2.3
	var clock_h := px * 4.6
	_clock.put(Rect2(x, room.position.y, wide, clock_h))
	_day_facts.put(Rect2(x, room.position.y + clock_h + 4.0, wide, room.size.y - clock_h - button * 2.0 - 14.0))
	_today_button.put(Rect2(x, room.end.y - button * 2.0 - 5.0, wide, button), px)
	_filter_button.put(Rect2(x, room.end.y - button, wide, button), px)
	_seat_parties()


func _seat_parties() -> void:
	var button := px * 2.5
	var half := room.size.x * 0.5
	var hosting := _PARTY.hosting()
	_host_card.put(Rect2(room.position, Vector2(half if hosting else room.size.x, room.size.y)))
	_guest_card.put(Rect2(room.position.x + half + 6.0, room.position.y, half - 6.0, room.size.y))
	var x := room.position.x + 14.0
	var wide := half - 34.0
	var low := room.end.y - button - 16.0
	_visit_own.put(Rect2(x, low - button - 6.0, wide, button), int(px * 1.1))
	_begin.put(Rect2(x, low - button - 6.0, wide * 0.49, button), px)
	_cancel.put(Rect2(x + wide * 0.51, low - button - 6.0, wide * 0.49, button), px)
	_door.put(Rect2(x, low, wide, button), px)
	_guest_list.put(Rect2(room.position.x + half + 18.0, room.position.y + px * 5.0, half - 34.0, room.size.y - px * 5.0 - 18.0), 1, px * 2.5, px)
	half = room.size.x * 0.46
	_guests.put(Rect2(room.position, Vector2(half, room.size.y)), 1, px * 3.8, px)
	_party_facts.put(Rect2(room.position.x + half + 6.0, room.position.y, room.size.x - half - 6.0, room.size.y))
	x = room.position.x + half + 22.0
	wide = room.size.x - half - 40.0
	var both := _yes.visible and _no.visible
	_yes.put(Rect2(x if both else x + wide * 0.23, low - button - 6.0, wide * 0.49, button), px)
	_no.put(Rect2(x + wide * (0.51 if both else 0.23), low - button - 6.0, wide * 0.49, button), px)
	_go.put(Rect2(x + wide * 0.18, low, wide * 0.64, button), int(px * 1.1))
	_none.put(room)


func fill() -> void:
	_read_today()
	if Vector2i(_picked.x, _picked.y) != _shown:
		_picked = Vector3i(_shown.x, _shown.y, 1) if _shown != Vector2i(_today.x, _today.y) else _today
	_fill_month()
	_filter_button.say(_FILTERS[_filter])
	_today_button.disabled = _picked == _today
	_fill_parties()
	for sketch: Sketch in [_heading, _week, _day_facts, _clock, _host_card, _guest_card, _party_facts]:
		sketch.queue_redraw()


func _fill_parties() -> void:
	var mine := _BOOK.mine()
	var live := _BOOK.on(mine)
	var hosting := not mine.is_empty()
	_sure = _sure and hosting and not live
	_visit_own.visible = live
	_begin.visible = hosting and not live
	_cancel.visible = _begin.visible
	_cancel.say("Yes, Cancel It" if _sure else "Cancel Party")
	_door.visible = hosting
	_door.say("Make It Private" if bool(mine.get("public", true)) else "Make It Public")
	_guest_card.visible = hosting
	var guests: Array = (mine.get("guests", {}) as Dictionary).values()
	_guest_list.visible = not guests.is_empty()
	for tile: Tile in _guest_list.tiles:
		tile.visible = tile.at < guests.size()
		if tile.visible:
			tile.tint = [FORM.GREY, FORM.GREEN, FORM.RED][int(guests[tile.at]["said"])]
			tile.queue_redraw()
	_invited = _BOOK.others().slice(0, _MOST)
	var party := _pick_of()
	for tile: Tile in _guests.tiles:
		tile.visible = tile.at < _invited.size()
		tile.show_as(false, tile.visible and _SHOP.key_of(_invited[tile.at]) == _SHOP.key_of(party))
	_guests.visible = not _invited.is_empty()
	_party_facts.visible = _guests.visible
	_go.visible = _guests.visible
	var full := int(party.get("inside", 0)) >= _SHOP.MOST
	_go.disabled = not _BOOK.on(party) or full
	_go.say("It's Full" if full else ("Go to Party" if _BOOK.on(party) else "Not Yet"))
	var asked := bool(party.get("asked", false))
	_yes.visible = asked and int(party["said"]) != _HALL.YES
	_no.visible = asked and int(party["said"]) != _HALL.NO
	_none.visible = _invited.is_empty()
	if room.size.y > 2.0:
		_seat_parties()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_tick += delta
	# The colon of the clock is lit for three quarters of each second.
	var lit := fmod(_tick, 1.0) < 0.75
	if lit == _colon:
		return
	_colon = lit
	_clock.queue_redraw()
	if not lit:
		return
	if tab > 0:
		_fill_parties()
		for sketch: Sketch in [_host_card, _guest_card, _party_facts]:
			sketch.queue_redraw()


func _read_today() -> void:
	var now := ToonNet.clock()
	_today = Vector3i(int(now.get("year", 2026)), int(now.get("month", 1)), int(now.get("day", 1)))


func _step_month(step: int) -> void:
	var month := _shown.x * 12 + _shown.y - 1 + step
	# There is nothing to see in the months that are over.
	if month < _today.x * 12 + _today.y - 1:
		return
	_shown = Vector2i(floori(float(month) / 12.0), month % 12 + 1)
	fill()


func _pick(at: int) -> void:
	_picked = _dates[at]
	fill()


func _fill_month() -> void:
	var first := _weekday(Vector3i(_shown.x, _shown.y, 1))
	var count := _days_in(_shown)
	var before := _shown.x * 12 + _shown.y - 2
	var last := Vector2i(floori(float(before) / 12.0), before % 12 + 1)
	var after := before + 2
	var next := Vector2i(floori(float(after) / 12.0), after % 12 + 1)
	for tile: Tile in _days:
		var day := tile.at - first + 1
		var inside := day >= 1 and day <= count
		if inside:
			_dates[tile.at] = Vector3i(_shown.x, _shown.y, day)
		elif day < 1:
			_dates[tile.at] = Vector3i(last.x, last.y, _days_in(last) + day)
		else:
			_dates[tile.at] = Vector3i(next.x, next.y, day - count)
		tile.mouse_filter = MOUSE_FILTER_PASS if inside else MOUSE_FILTER_IGNORE
		tile.show_as(not inside, _dates[tile.at] == _picked)
		tile.tooltip_text = "\n".join(_events(_dates[tile.at])) if inside else ""
	_left.visible = _shown != Vector2i(_today.x, _today.y)


func _days_in(month: Vector2i) -> int:
	if month.y == 2 and (month.x % 400 == 0 or (month.x % 4 == 0 and month.x % 100 != 0)):
		return 29
	return _DAYS_IN[month.y]


func _weekday(date: Vector3i) -> int:
	var stamp := Time.get_unix_time_from_datetime_dict({"year": date.x, "month": date.y, "day": date.z, "hour": 12})
	return int(Time.get_datetime_dict_from_unix_time(stamp).get("weekday", 0))


func _events(date: Vector3i) -> PackedStringArray:
	var rows := _HOLIDAYS.lines(date.x, date.y, date.z, _filter != _ONLY_PARTIES)
	if _filter == _ONLY_HOLIDAYS:
		return rows
	if _PARTY.hosting() and _party_day(_BOOK.mine()) == date:
		rows.append(_MINE)
	# Strangers' parties would bury the ones this Toon has been asked to.
	for party: Dictionary in _BOOK.others():
		if bool(party["asked"]) and int(party["said"]) != _HALL.NO and _party_day(party) == date:
			rows.append("%s party, %s" % [_WINDOW.whose(String(party["name"])), _WINDOW.time_words(float(party["start"]))])
	return rows


func _is_party(row: String) -> bool:
	return row == _MINE or row.contains(" party, ")


func _party_day(party: Dictionary) -> Vector3i:
	var when := _BOOK.local(float(party["start"]))
	return Vector3i(int(when["year"]), int(when["month"]), int(when["day"]))


func _draw_heading(on: Sketch) -> void:
	ART.fit(on, "%s %d" % [_MONTHS[_shown.y], _shown.x], on.size * 0.5, int(px * 1.6), on.size.x, _CORAL.darkened(0.45))


func _draw_week(on: Sketch) -> void:
	for day: int in 7:
		ART.fit(on, _WEEKDAYS[day], Vector2(on.size.x / 7.0 * (float(day) + 0.5) - 1.5, on.size.y * 0.5), px, on.size.x / 7.0, FORM.INK)


func _draw_day(tile: Tile) -> void:
	var box := tile.inside()
	var date := _dates[tile.at]
	var letters := mini(px, int(box.size.y * 0.32))
	var hub := box.position + Vector2(letters * 0.95, letters * 0.9)
	if date == _today:
		tile.draw_circle(hub, letters * 0.82, FORM.INK, true, -1.0, true)
		tile.draw_circle(hub, letters * 0.82 - 1.6, FORM.YELLOW, true, -1.0, true)
	ART.write(tile, str(date.z), hub, letters, letters * 2.0, FORM.INK if not tile.dull else Color(FORM.INK, 0.4))
	if tile.dull:
		return
	var rows := _events(date)
	if rows.is_empty():
		return
	# There is no room for names here, so each event is a colored dot with its first words.
	var small := maxi(int(letters * 0.66), 8)
	var y := box.position.y + letters * 1.95
	for row: int in mini(rows.size(), 2):
		if y + small * 0.6 > box.end.y:
			break
		var color := _VIOLET if _is_party(rows[row]) else _CORAL.darkened(0.1)
		tile.draw_circle(Vector2(box.position.x + small * 0.7, y), small * 0.3, color, true, -1.0, true)
		tile.draw_string(ToonGui.font(), Vector2(box.position.x + small * 1.2, y + small * 0.36), rows[row], HORIZONTAL_ALIGNMENT_LEFT, box.size.x - small * 1.5, small, FORM.INK, TextServer.JUSTIFICATION_NONE)
		y += small * 1.2
	if rows.size() > 2:
		ART.write(tile, "+%d" % (rows.size() - 2), Vector2(box.end.x - letters * 0.8, hub.y), small, letters * 2.0, _CORAL.darkened(0.4))


func _draw_day_facts(on: Sketch) -> void:
	panel(on, _CORAL)
	var y := px * 1.6
	y = line(on, _WHOLE_DAYS[_weekday(_picked)], y, int(px * 1.2))
	y = line(on, "%s %d" % [_MONTHS[_picked.y], _picked.z], y, px, _CORAL.darkened(0.45)) - px * 0.3
	rule(on, y, _CORAL)
	y += 6.0
	var rows: PackedStringArray = []
	for row: String in _events(_picked):
		rows.append(row)
		if _HOLIDAYS.is_silly_day(row):
			rows.append_array(_HOLIDAYS.silly_turns())
	if rows.is_empty():
		prose(on, "Nothing special is planned. A good day to go fishing!", Rect2(12.0, y, on.size.x - 27.0, minf(on.size.y - y - 10.0, px * 7.0)), px, Color(FORM.INK, 0.75))
		return
	var step := minf((on.size.y - y - 10.0) / float(rows.size()), px * 4.4)
	for row: String in rows:
		var color := _VIOLET if _is_party(row) else _CORAL
		ART.shape(on, Rect2(10.0, y + 2.0, on.size.x - 23.0, step - 5.0), 7.0, color.lightened(0.75), color.lightened(0.5), color.darkened(0.35), 1.6)
		if step < px * 3.2:
			ART.fit(on, row, Vector2(on.size.x * 0.5 - 1.5, y + step * 0.5 - 0.5), mini(px, int(step * 0.62)), on.size.x - 35.0, FORM.INK)
		else:
			prose(on, row, Rect2(16.0, y + 3.0, on.size.x - 35.0, step - 8.0), px)
		y += step


func _draw_clock(on: Sketch) -> void:
	panel(on, FORM.BLUE)
	var now := ToonNet.clock()
	var hour := int(now.get("hour", 0))
	var shown := 12 if hour % 12 == 0 else hour % 12
	var middle := on.size.x * 0.5
	ART.fit(on, "Toontown Time", Vector2(middle, on.size.y * 0.29), px, on.size.x - 20.0, FORM.BLUE.darkened(0.4))
	var y := on.size.y * 0.64
	var letters := int(px * 1.6)
	# The hour and the minute keep their places while the colon blinks.
	ART.write(on, str(shown), Vector2(middle - letters * 0.65, y), letters, on.size.x, FORM.INK, Color.TRANSPARENT, 0, 1.0)
	if _colon:
		ART.write(on, ":", Vector2(middle - letters * 0.42, y), letters, on.size.x, FORM.INK)
	ART.write(on, "%02d %s" % [int(now.get("minute", 0)), "PM" if hour >= 12 else "AM"], Vector2(middle - letters * 0.18, y), letters, on.size.x, FORM.INK, Color.TRANSPARENT, 0, 0.0)


func _draw_host(on: Sketch) -> void:
	panel(on, _VIOLET)
	var mine := _BOOK.mine()
	var middle := on.size.x * 0.5
	if mine.is_empty():
		var side := on.size.y * 0.42
		on.draw_texture_rect(FORM.icon("party"), Rect2(middle - side * 0.5, on.size.y * 0.07, side, side), false)
		ART.fit(on, "You have no party planned", Vector2(middle, on.size.y * 0.58), int(px * 1.5), on.size.x - 40.0, FORM.INK)
		prose(on, "Go to a playground Party Gate to plan your own party! A party costs at least %s, and more for each activity." % beans(_SHOP.BASE), Rect2(on.size.x * 0.15, on.size.y * 0.66, on.size.x * 0.7, on.size.y * 0.24), px)
		return
	var live := _BOOK.on(mine)
	var y := line(on, "Your party is on!" if live else "Your party is planned!", px * 1.9, int(px * 1.4))
	if live:
		y = line(on, "%s, %d of %d Toons are there" % [_BOOK.when(mine), int(mine["inside"]), _SHOP.MOST], y, px, _VIOLET.darkened(0.45))
	else:
		y = line(on, "%s, %s" % [_WINDOW.day_words(float(mine["start"])), _WINDOW.time_words(float(mine["start"]))], y, px, _VIOLET.darkened(0.45))
		y = line(on, _BOOK.when(mine), y, px)
	y = line(on, "Any Toon can come" if bool(mine["public"]) else "Only invited Toons can come", y, px)
	y = _sights(on, String(mine["layout"]), y)
	var low := on.size.y - px * 5.0 - 42.0
	if _sure:
		ART.fit(on, "You would get %s back." % beans(int(int(mine["cost"]) * _SHOP.REFUND)), Vector2(middle, low - px * 0.4), px, on.size.x - 30.0, FORM.RED.darkened(0.3))
		low -= px * 1.4
	prose(on, _SHOP.summary(String(mine["layout"])), Rect2(16.0, y, on.size.x - 36.0, maxf(low - y, px)), px)


## Pictures of what is at the party, in one row.
func _sights(on: Sketch, layout: String, y: float) -> float:
	var acts := _SHOP.highlights(layout)
	if acts.is_empty():
		acts = [_SHOP.row("a", _SHOP.CLOCK)]
	var side := minf(px * 3.4, (on.size.x - 40.0) / float(acts.size()) - 4.0)
	var x := (on.size.x - (side + 4.0) * float(acts.size())) * 0.5
	for act: Dictionary in acts:
		on.draw_circle(Vector2(x + side * 0.5, y + side * 0.5), side * 0.5, Color(0.68, 0.87, 0.55), true, -1.0, true)
		on.draw_texture_rect(_SHOP.picture("a", int(act["id"])), Rect2(x + side * 0.05, y + side * 0.05, side * 0.9, side * 0.9), false)
		x += side + 4.0
	return y + side + 6.0


func _draw_guests(on: Sketch) -> void:
	panel(on, _VIOLET)
	var guests: Array = (_BOOK.mine().get("guests", {}) as Dictionary).values()
	var coming := guests.filter(func(guest: Dictionary) -> bool: return int(guest["said"]) == _HALL.YES).size()
	var y := line(on, "Your Guests", px * 1.7, int(px * 1.3))
	line(on, "%d invited, %d coming" % [guests.size(), coming] if not guests.is_empty() else "Nobody was invited", y, px, _VIOLET.darkened(0.45))


func _draw_guest(tile: Tile) -> void:
	var guests: Array = (_BOOK.mine().get("guests", {}) as Dictionary).values()
	if tile.at >= guests.size():
		return
	var box := tile.inside()
	var said := int(guests[tile.at]["said"])
	ART.fit(tile, String(guests[tile.at]["name"]), Vector2(10.0, box.get_center().y), px, box.size.x * 0.58, FORM.INK, 0.0)
	ART.fit(tile, _ANSWERS[said], Vector2(box.end.x - 8.0, box.get_center().y), int(px * 0.9), box.size.x * 0.36, Color(FORM.INK, 0.8), 1.0)


## The party that is picked on the list, or the first one.
func _pick_of() -> Dictionary:
	for party: Dictionary in _invited:
		if _SHOP.key_of(party) == _chosen:
			return party
	return _invited[0] if not _invited.is_empty() else {}


func _draw_invite(tile: Tile) -> void:
	if tile.at >= _invited.size():
		return
	var row := _invited[tile.at]
	var box := tile.inside()
	var side := box.size.y * 0.8
	var asked := bool(row["asked"])
	tile.draw_texture_rect(FORM.icon("letter" if asked else "party"), Rect2(box.position + Vector2(6.0, box.size.y * 0.1), Vector2(side, side)), false)
	var x := side + 16.0
	ART.fit(tile, "%s Party" % _WINDOW.whose(String(row["name"])), Vector2(x, box.size.y * 0.34), px, box.size.x - x - 8.0, FORM.INK, 0.0)
	var words := _BOOK.when(row)
	if asked:
		words += ", " + ["you're invited!", "you're coming", "you said no"][int(row["said"])]
	ART.fit(tile, words, Vector2(x, box.size.y * 0.7), int(px * 0.9), box.size.x - x - 8.0, Color(FORM.INK, 0.75), 0.0)


func _draw_party(on: Sketch) -> void:
	panel(on, _TEAL)
	var row := _pick_of()
	if row.is_empty():
		return
	var live := _BOOK.on(row)
	var y := line(on, "%s Party" % _WINDOW.whose(String(row["name"])), px * 1.9, int(px * 1.35))
	y = line(on, "You are invited!" if bool(row["asked"]) else "Everyone can come!", y, px, _TEAL.darkened(0.45))
	y = line(on, _BOOK.when(row) if live else "%s, %s" % [_WINDOW.day_words(float(row["start"])), _WINDOW.time_words(float(row["start"]))], y, px)
	y = line(on, "%d of %d Toons are there" % [int(row["inside"]), _SHOP.MOST] if live else _BOOK.when(row), y, px)
	y = _sights(on, String(row["layout"]), y)
	prose(on, _SHOP.summary(String(row["layout"])), Rect2(18.0, y, on.size.x - 40.0, maxf(on.size.y - y - px * 5.0 - 36.0, px)), px)


func _draw_none(on: Sketch) -> void:
	var side := on.size.y * 0.42
	on.draw_texture_rect(FORM.icon("letter"), Rect2((on.size.x - side) * 0.5, on.size.y * 0.08, side, side), false, Color(1.0, 1.0, 1.0, 0.7))
	ART.fit(on, "No invitations right now", Vector2(on.size.x * 0.5, on.size.y * 0.6), int(px * 1.5), on.size.x - 40.0, FORM.INK)
	prose(on, "When a Toon invites you or plans a party for everyone, it is listed here. You can also ask at a playground Party Gate.", Rect2(on.size.x * 0.18, on.size.y * 0.67, on.size.x * 0.64, on.size.y * 0.2), px)


func _reply(yes: bool) -> void:
	var party := _pick_of()
	party["said"] = _HALL.YES if yes else _HALL.NO
	_BOOK.send("reply", {"host": int(party["av"]), "yes": yes})
	fill()


func _travel(party: Dictionary) -> void:
	if _PARTY.visit_key(_SHOP.key_of(party)):
		go_to.emit(_PARTY_ZONE)
