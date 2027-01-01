extends Control

## Everything drawn over a round of golf: the hole's card, the toons and their swings, the
## power bar, the key hints, the words that pop up after a shot, and the score card.

signal left_course

const _HUES := preload("res://scenes/gui/color_help.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _G := preload("res://scenes/gui/game_art.gd")
const _CLOCK := preload("res://scenes/gui/game_clock.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _BRIGHT := preload("res://scenes/gui/bright_card.gd")
const _LOOK := _G.LOOK
const _ART := _G.ART
const _GOOD := Color(0.16, 0.62, 0.2)
const _BAD := Color(0.86, 0.16, 0.14)
const _GRASS := Color(0.27, 0.68, 0.25)
const _SAID := {
	-4: "Condor!", -3: "Albatross!", -2: "Eagle!", -1: "Birdie!", 0: "Par!",
	1: "Bogey", 2: "Double Bogey", 3: "Triple Bogey",
}

var game: Dictionary = {}
var mine := false
## 0 to 100 while the swing is held, or -1.
var power := -1
var last_power := -1
var high := false
var rewards: PackedStringArray = []

var _clock: Control
var _card_button: _FORM.Push
var _exit: _FORM.Push
var _open := false
var _age := 0.0
var _turn_key := ""
var _turn_age := 99.0
var _shout := ""
var _under := ""
var _shout_ink := Color.WHITE
var _shout_age := 99.0
var _news := ""
var _news_tint := Color.WHITE
var _news_age := 99.0
var _gone_seen := 0
var _phase_age := 0.0
var _phase := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clock = _CLOCK.new()
	add_child(_clock)
	_card_button = _press("Score Card", _LOOK.GREEN)
	_card_button.pressed.connect(func() -> void: _open = not _open)
	_exit = _press("Exit Course", _LOOK.RED)
	_exit.pressed.connect(func() -> void: left_course.emit())


func _press(words: String, tint: Color) -> _FORM.Push:
	var button := _FORM.Push.new(words, tint)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(button)
	return button


func shout(words: String, under: String, ink: Color) -> void:
	_shout = words
	_under = under
	_shout_ink = ink
	_shout_age = 0.0


func tell(words: String, tint: Color) -> void:
	_news = words
	_news_tint = tint
	_news_age = 0.0


## Says how a finished hole went against its par.
func call_score(strokes: int, par: int, sunk: bool) -> void:
	var over := strokes - par
	if sunk and strokes == 1:
		shout("Hole In One!", "", _LOOK.ORANGE)
	elif sunk:
		shout(String(_SAID.get(over, "+%d" % over)), "", _GOOD if over < 0 else (_LOOK.BLUE if over == 0 else _BAD))
	else:
		shout("Out of swings!", "%s on this hole" % _versus(over), _BAD)


func _process(delta: float) -> void:
	_age += delta
	_turn_age += delta
	_shout_age += delta
	_news_age += delta
	_phase_age += delta
	var phase := String(game.get("phase", ""))
	if phase != _phase:
		_phase = phase
		_phase_age = 0.0
	var turn_key := "%d:%d" % [int(game.get("hole_i", 0)), int(game.get("turn", 0))]
	if (phase == "tee" or phase == "aim") and turn_key != _turn_key:
		_turn_key = turn_key
		_turn_age = 0.0
	var gone: Array = game.get("gone", [])
	if gone.size() > _gone_seen:
		tell("%s has left the golf course." % String(gone[gone.size() - 1]["name"]), _LOOK.PURPLE)
	_gone_seen = gone.size()
	_lay_out(phase)
	queue_redraw()


func wants_pointer() -> bool:
	return is_visible_in_tree() and (_exit.visible or _open)


func _lay_out(phase: String) -> void:
	var k := _G.step(self)
	var view := size
	var timed := phase == "tee" or phase == "aim" or phase == "card"
	_clock.visible = timed and not (_open and phase != "card")
	var face := Rect2(view.x - 123.0 * k, 15.0 * k, 114.0 * k, 114.0 * k)
	_clock.call("put", face.get_center() + _UI.shift("golf_clock", face, view), 44.0 * k)
	var whole := MiniGolfRules.AIM_TIME
	if phase == "tee":
		whole = MiniGolfRules.TEE_TIME
	elif phase == "card":
		whole = MiniGolfRules.CARD_TIME
	_clock.set("ticks", mine or phase == "card")
	_clock.call("show_time", float(game.get("timer", 0.0)), whole)
	_card_button.visible = phase != "card" and phase != "fly" and phase != ""
	_card_button.say("Close" if _open else "Score Card")
	var button_area := Rect2(view.x - 150.0 * k, view.y - 54.0 * k, 136.0 * k, 40.0 * k)
	_fit(_card_button, button_area.get_center() + _UI.shift("golf_button", button_area, view), button_area.size, 18.0 * k)
	_exit.visible = phase == "card"
	_fit(_exit, Vector2(view.x * 0.5, _board_box(k).end.y - 34.0 * k), Vector2(170.0, 42.0) * k, 20.0 * k)


func _fit(button: _FORM.Push, middle: Vector2, area: Vector2, px: float) -> void:
	button.put(Rect2(middle - area * 0.5, area), maxi(int(px), 8))


func _draw() -> void:
	if game.is_empty():
		return
	var k := _G.step(self)
	var phase := String(game.get("phase", ""))
	if phase == "fly":
		_draw_flight(k)
	elif phase == "card":
		_draw_board(k, true)
	else:
		draw_set_transform(_UI.shift("golf_card", Rect2(14.0 * k, 14.0 * k, 272.0 * k, (76.0 if _rows() < 2 else 84.0 + 40.0 * _rows()) * k), size))
		_draw_hole(k)
		_draw_toons(k)
		draw_set_transform(Vector2.ZERO)
		if _open:
			_draw_board(k, false)
		else:
			draw_set_transform(_UI.shift("golf_power", Rect2(size.x * 0.5 - 240.0 * k, size.y - 130.0 * k, 480.0 * k, 118.0 * k), size))
			_draw_hints(k, phase)
			draw_set_transform(Vector2.ZERO)
			_draw_turn(k, phase)
	if not _open and phase != "card":
		_G.shout(self, _shout, _under, _shout_ink, Vector2(size.x * 0.5, size.y * 0.36), _shout_age, 2.6, k)
	if _news_age < 4.5:
		var shown := clampf(minf(_news_age / 0.2, (4.5 - _news_age) / 0.4), 0.0, 1.0)
		_G.news(self, _news, Vector2(size.x * 0.5, size.y * 0.13), _news_tint, k, shown)


func _versus(over: int) -> String:
	return "Even par" if over == 0 else ("%+d" % over)


func _draw_flight(k: float) -> void:
	var hole_id := int(game.get("hole", 0))
	var slide := 1.0 - pow(1.0 - clampf(_phase_age / 0.45, 0.0, 1.0), 3.0)
	var middle := Vector2(size.x * 0.5, lerpf(-90.0, 78.0, slide) * k)
	var words := MiniGolfRules.hole_title(hole_id)
	var wide := maxf(_G.wide(words, int(38.0 * k)) + 120.0 * k, 380.0 * k)
	var box := Rect2(middle - Vector2(wide * 0.5, 52.0 * k), Vector2(wide, 112.0 * k))
	_ART.card(self, box, 22.0 * k, _GRASS, 5.0 * k)
	_ART.write(self, words, middle - Vector2(0.0, 8.0 * k), int(38.0 * k), wide - 30.0 * k, _GRASS.darkened(0.35), Color.WHITE, int(4.0 * k), 0.5, ToonGui.sign_font())
	_ART.write(self, "Hole %d of %d     Par %d" % [int(game.get("hole_i", 0)) + 1, int(game.get("hole_n", 1)), _par(hole_id)], middle + Vector2(0.0, 33.0 * k), int(21.0 * k), wide - 30.0 * k, _ART.INK)
	_LOOK.banner(self, MiniGolfRules.course_title(int(game.get("course", 0))), Rect2(middle.x - 160.0 * k, box.position.y - 18.0 * k, 320.0 * k, 36.0 * k), _LOOK.BLUE, k)
	var flown: Array = game.get("flown", [])
	var slot := (game.get("avs", []) as Array).find(ToonRoster.avatar_id())
	if slot >= 0 and slot < flown.size() and bool(flown[slot]):
		_G.news(self, "Waiting for the other Toons...", Vector2(size.x * 0.5, size.y - 44.0 * k), _LOOK.BLUE, k)
	else:
		_G.hints(self, [[[_G.key("jump"), "Click"], "Start playing"]], Vector2(size.x * 0.5, size.y - 44.0 * k), size.x * 0.9, k)


func _par(hole_id: int) -> int:
	return int(MiniGolfRules.hole(hole_id)["par"])


func _strokes(player: int) -> int:
	var scores: Array = game.get("scores", [])
	var hole_i := int(game.get("hole_i", 0))
	if player < 0 or player >= scores.size() or hole_i >= (scores[player] as Array).size():
		return 0
	return int((scores[player] as Array)[hole_i])


func _draw_hole(k: float) -> void:
	var hole_id := int(game.get("hole", 0))
	var box := Rect2(14.0 * k, 14.0 * k, 272.0 * k, 76.0 * k)
	_ART.card(self, box, 18.0 * k, _GRASS, 4.0 * k)
	var hub := box.position + Vector2(40.0, 38.0) * k
	_ART.medal(self, hub, 27.0 * k, _GRASS, null, 0.1)
	_ART.write(self, str(int(game.get("hole_i", 0)) + 1), hub, int(28.0 * k), 40.0 * k, Color.WHITE, _GRASS.darkened(0.6), int(6.0 * k))
	_ART.write(self, MiniGolfRules.hole_title(hole_id), box.position + Vector2(76.0, 26.0) * k, int(21.0 * k), 184.0 * k, _GRASS.darkened(0.4), Color.TRANSPARENT, 0, 0.0)
	var most := MiniGolfRules.max_swings(hole_id)
	var swing := mini(_strokes(int(game.get("turn", 0))) + (1 if String(game.get("phase", "")) in ["tee", "aim"] else 0), most)
	_ART.write(self, "Par %d     Swing %d of %d" % [_par(hole_id), maxi(swing, 1), most], box.position + Vector2(76.0, 51.0) * k, int(17.0 * k), 184.0 * k, _BAD if swing >= most else _ART.INK, Color.TRANSPARENT, 0, 0.0)


func _draw_toons(k: float) -> void:
	var names: Array = game.get("names", [])
	if names.size() < 2:
		return
	var ins: Array = game.get("ins", [])
	for index: int in names.size():
		var now := index == int(game.get("turn", 0))
		var tint := MiniGolfRules.BALL_COLORS[index % MiniGolfRules.BALL_COLORS.size()]
		var box := Rect2((14.0 + (8.0 if now else 0.0)) * k, (98.0 + 40.0 * index) * k, 230.0 * k, 36.0 * k)
		var rim := _ART.GOLD if now else tint.darkened(0.25)
		_ART.shape(self, box, 18.0 * k, Color.WHITE if now else Color(1.0, 1.0, 1.0, 0.85), tint.lightened(0.7), rim, (3.0 if now else 2.0) * k)
		_ball(box.position + Vector2(19.0, 18.0) * k, 11.0 * k, tint, index + 1)
		_ART.fit(self, String(names[index]), box.position + Vector2(38.0, 18.0) * k, int(17.0 * k), 142.0 * k, _ART.INK, 0.0)
		var done := index < ins.size() and bool(ins[index])
		_ART.write(self, str(_strokes(index)), box.position + Vector2(200.0, 18.0) * k, int(20.0 * k), 30.0 * k, _GOOD if done else _ART.INK)


func _ball(hub: Vector2, r: float, tint: Color, number: int) -> void:
	draw_circle(hub, r, tint.darkened(0.4), true, -1.0, true)
	draw_circle(hub, r * 0.86, tint, true, -1.0, true)
	draw_circle(hub - Vector2(0.3, 0.35) * r, r * 0.28, Color(1.0, 1.0, 1.0, 0.7), true, -1.0, true)
	_HUES.draw_mark(self, str(number), hub, int(r * 1.4))


func _draw_turn(k: float, phase: String) -> void:
	if (game.get("names", []) as Array).size() < 2 or not (phase == "tee" or phase == "aim") or _turn_age > 2.4:
		return
	var names: Array = game["names"]
	var turn := clampi(int(game.get("turn", 0)), 0, names.size() - 1)
	var shown := clampf(minf(_turn_age / 0.2, (2.4 - _turn_age) / 0.4), 0.0, 1.0)
	var words := "Your turn!" if mine else "It's %s's turn" % String(names[turn])
	_G.news(self, words, Vector2(size.x * 0.5, size.y * 0.21), _LOOK.GREEN if mine else _LOOK.BLUE, k * (1.25 if mine else 1.0), shown)


func _draw_hints(k: float, phase: String) -> void:
	var room := size.x - 360.0 * k
	var foot := Vector2(size.x * 0.5, size.y - 34.0 * k)
	var look := [[_G.key("camera")], "Behind the ball" if high else "See the whole hole"]
	if not mine or not (phase == "tee" or phase == "aim"):
		if phase == "tee" or phase == "aim" or phase == "roll":
			_G.hints(self, [look], foot, room, k * 0.9)
		return
	if phase == "tee":
		_G.hints(self, [[[_G.key("left"), _G.key("right")], "Pick a spot"], [[_G.key("jump"), "Click"], "Tee off"]], foot, room, k)
		return
	_draw_power(k)
	if power >= 0:
		_G.hints(self, [[["Let go"], "Swing!"], [["Right-click"], "Change your mind"]], foot, room, k)
	else:
		_G.hints(self, [[[_G.key("left"), _G.key("right"), "Right-drag"], "Aim"], [[_G.key("forward")], "Face the cup"], [["Hold " + _G.key("jump"), "Hold click"], "Swing"], look], foot, room, k)


func _draw_power(k: float) -> void:
	var tube := Rect2(size.x * 0.5 - 230.0 * k, size.y - 98.0 * k, 460.0 * k, 28.0 * k)
	var bend := tube.size.y * 0.5
	_ART.blob(self, tube.grow(5.0 * k), bend + 5.0 * k, Color.WHITE, Color(0.85, 0.88, 0.96))
	_ART.blob(self, tube.grow(1.5 * k), bend, _ART.INK, _ART.INK)
	_ART.blob(self, tube, bend, Color(0.3, 0.32, 0.45), Color(0.42, 0.44, 0.58))
	if power > 0:
		var part := float(power) / 100.0
		var tint := Color(0.35, 0.85, 0.3).lerp(Color(1.0, 0.85, 0.15), clampf(part * 2.0, 0.0, 1.0)).lerp(Color(0.95, 0.2, 0.12), clampf(part * 2.0 - 1.0, 0.0, 1.0))
		_ART.blob(self, Rect2(tube.position, Vector2(maxf(tube.size.x * part, tube.size.y), tube.size.y)), bend, tint.lightened(0.35), tint)
	for mark: int in [25, 50, 75]:
		var x := tube.position.x + tube.size.x * mark / 100.0
		draw_line(Vector2(x, tube.position.y + tube.size.y * 0.55), Vector2(x, tube.end.y - 2.0 * k), Color(1.0, 1.0, 1.0, 0.55), 2.0 * k)
	if last_power > 0:
		# A little flag where the last swing landed on the bar, to do a touch more or less.
		var x := tube.position.x + tube.size.x * last_power / 100.0
		var tip := Vector2(x, tube.position.y - 3.0 * k)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-8.0, -13.0) * k, tip + Vector2(8.0, -13.0) * k]), _ART.GOLD)
		_ART.write(self, "Last", tip - Vector2(0.0, 21.0 * k), int(13.0 * k), 60.0 * k, Color.WHITE, _ART.INK, int(4.0 * k))
	var words := "%d%%" % power if power >= 0 else "Power"
	_ART.write(self, words, tube.get_center(), int(19.0 * k), 120.0 * k, Color.WHITE, _ART.INK, int(6.0 * k))


func _rows() -> int:
	return (game.get("names", []) as Array).size() + (game.get("gone", []) as Array).size()


func _board_box(k: float) -> Rect2:
	var holes := int(game.get("hole_n", 3))
	var final := String(game.get("phase", "")) == "card"
	var wide := (330.0 + 48.0 * holes + (90.0 if final else 0.0)) * k
	wide = maxf(wide, 600.0 * k)
	var tall := (150.0 + 40.0 * _rows()) * k
	if final:
		tall += (66.0 + 24.0 * rewards.size() + (26.0 if _tie() != "" else 0.0)) * k
	return Rect2((size - Vector2(wide, tall)) * 0.5, Vector2(wide, tall))


func _draw_board(k: float, final: bool) -> void:
	var box := _board_box(k)
	var names: Array = game.get("names", [])
	var title := MiniGolfRules.course_title(int(game.get("course", 0)))
	if final:
		title = "%s wins!" % String(game.get("winner", "")) if _rows() > 1 else "Course complete!"
	if final:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.2, 0.35))
	_BRIGHT.frame(self, box, title, _GRASS, k)
	var holes: Array = game.get("holes", [])
	var left := box.position.x + 24.0 * k
	var first := box.position.x + 246.0 * k
	var span := box.size.x - 330.0 * k - (90.0 if final else 0.0) * k
	var each := minf(span / maxf(holes.size(), 1.0), 62.0 * k)
	var total_x := first + each * holes.size() + 24.0 * k
	var y := box.position.y + 80.0 * k
	var par_all := 0
	var now := -1 if final else int(game.get("hole_i", 0))
	if now >= 0:
		_ART.blob(self, Rect2(first + each * (now - 0.5) + 2.0 * k, y - 16.0 * k, each - 4.0 * k, (64.0 + 40.0 * _rows()) * k), 10.0 * k, Color(1.0, 0.9, 0.35, 0.75), Color(1.0, 0.82, 0.25, 0.75))
	_ART.write(self, "Hole", Vector2(left, y), int(18.0 * k), 90.0 * k, _GRASS.darkened(0.35), Color.TRANSPARENT, 0, 0.0)
	_ART.write(self, "Par", Vector2(left, y + 26.0 * k), int(18.0 * k), 90.0 * k, _ART.INK, Color.TRANSPARENT, 0, 0.0)
	for index: int in holes.size():
		var x := first + each * index
		var par := _par(int(holes[index]))
		par_all += par
		_ART.write(self, str(index + 1), Vector2(x, y), int(19.0 * k), each, _GRASS.darkened(0.35))
		_ART.write(self, str(par), Vector2(x, y + 26.0 * k), int(18.0 * k), each, _ART.INK)
	_ART.write(self, "Total", Vector2(total_x, y), int(18.0 * k), 80.0 * k, _GRASS.darkened(0.35))
	_ART.write(self, str(par_all), Vector2(total_x, y + 26.0 * k), int(18.0 * k), 60.0 * k, _ART.INK)
	if final:
		_ART.write(self, "Aiming", Vector2(total_x + 82.0 * k, y), int(16.0 * k), 80.0 * k, _GRASS.darkened(0.35))
	y += 62.0 * k
	var order: Array = game.get("ranks", []) if final else range(names.size())
	var place := 0
	for player: int in order:
		if player >= names.size():
			continue
		var row := Rect2(box.position.x + 16.0 * k, y - 18.0 * k, box.size.x - 32.0 * k, 36.0 * k)
		var tint := MiniGolfRules.BALL_COLORS[player % MiniGolfRules.BALL_COLORS.size()]
		if final and place == 0 and names.size() > 1:
			_ART.shape(self, row, 12.0 * k, Color(1.0, 0.93, 0.5, 0.9), Color(1.0, 0.82, 0.3, 0.9), _ART.GOLD.darkened(0.2), 2.0 * k)
		else:
			_ART.blob(self, row, 12.0 * k, Color(tint.lightened(0.75), 0.55), Color(tint.lightened(0.6), 0.55))
		if final and names.size() > 1:
			_ART.write(self, "%d." % (place + 1), Vector2(left + 8.0 * k, y), int(18.0 * k), 24.0 * k, _ART.INK)
		else:
			_ball(Vector2(left + 8.0 * k, y), 9.0 * k, tint, player + 1)
		_ART.fit(self, String(names[player]), Vector2(left + 26.0 * k, y), int(18.0 * k), 166.0 * k, _ART.INK, 0.0)
		_draw_scores((game.get("scores", []) as Array)[player], holes, first, each, total_x, y, k, 1.0)
		if final:
			var aims: Array = game.get("aims", [])
			_ART.write(self, _clock_words(float(aims[player]) if player < aims.size() else 0.0), Vector2(total_x + 82.0 * k, y), int(16.0 * k), 80.0 * k, _ART.INK)
		y += 40.0 * k
		place += 1
	for player: Dictionary in game.get("gone", []):
		_ART.fit(self, "%s (left)" % String(player["name"]), Vector2(left + 26.0 * k, y), int(17.0 * k), 190.0 * k, Color(_ART.INK, 0.45), 0.0)
		_draw_scores(player["scores"], holes, first, each, total_x, y, k, 0.45)
		y += 40.0 * k
	if not final:
		return
	if _tie() != "":
		_ART.write(self, _tie(), Vector2(box.get_center().x, y), int(16.0 * k), box.size.x - 40.0 * k, _LOOK.PURPLE.darkened(0.2))
		y += 26.0 * k
	for line: String in rewards:
		_ART.write(self, line, Vector2(box.get_center().x, y), int(18.0 * k), box.size.x - 40.0 * k, _LOOK.ORANGE.darkened(0.25))
		y += 24.0 * k


func _draw_scores(row: Array, holes: Array, first: float, each: float, total_x: float, y: float, k: float, shown: float) -> void:
	var total := 0
	for index: int in holes.size():
		var strokes := int(row[index]) if index < row.size() else 0
		if strokes <= 0:
			_ART.write(self, "-", Vector2(first + each * index, y), int(18.0 * k), each, Color(_ART.INK, 0.4 * shown))
			continue
		total += strokes
		var over := strokes - _par(int(holes[index]))
		var hub := Vector2(first + each * index, y)
		if over < 0:
			# Cards circle a score that beats par.
			draw_arc(hub, 14.0 * k, 0.0, TAU, 32, Color(_GOOD, shown), 2.2 * k, true)
		_ART.write(self, str(strokes), hub, int(19.0 * k), each, Color(_GOOD if over < 0 else (_BAD if over > 0 else _ART.INK), shown))
	_ART.write(self, str(total), Vector2(total_x, y), int(22.0 * k), 60.0 * k, Color(_ART.INK, shown))


## Two toons on the same score are split by who aimed for less time.
func _tie() -> String:
	var ranks: Array = game.get("ranks", [])
	var scores: Array = game.get("scores", [])
	if ranks.size() < 2 or int(ranks[0]) >= scores.size() or int(ranks[1]) >= scores.size():
		return ""
	var totals: Array[int] = [0, 0]
	for place: int in 2:
		for strokes: int in scores[int(ranks[place])]:
			totals[place] += strokes
	if totals[0] != totals[1]:
		return ""
	return "%s took less time to aim, and wins the tie!" % String(game.get("winner", ""))


func _clock_words(seconds: float) -> String:
	return "%d:%04.1f" % [int(seconds) / 60, fmod(seconds, 60.0)]
