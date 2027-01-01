extends Control

## Doodle training. Pick a trick, then toss three treats. A paw runs along a track, and a
## treat tossed while the paw is on the bright part teaches the most. Every round teaches
## something, and nothing here costs jellybeans or needs SpeedChat.

## The trick to do for real once the screen is gone, or -1.
signal finished(trick: int)

const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _BUTTON := preload("res://scenes/friends/friend_button.gd")
const _PORTRAIT := preload("res://scenes/pets/doodle_portrait.gd")
const _KENNEL := preload("res://scenes/pets/doodle_kennel.gd")
const NAMES: PackedStringArray = ["Jump", "Beg", "Play Dead", "Rollover", "Backflip", "Dance", "Speak"]
const TINTS: Array[Color] = [_LOOK.GREEN, _LOOK.ORANGE, _LOOK.PURPLE, _LOOK.BLUE, _LOOK.RED, _LOOK.PINK, _LOOK.TEAL]
const _HEALS: Array[Vector2i] = [Vector2i(5, 10), Vector2i(6, 12), Vector2i(7, 14), Vector2i(8, 16), Vector2i(9, 18), Vector2i(10, 20), Vector2i(11, 22)]
## doodle_kennel.EFFECTS in a few words.
const _SHORT: PackedStringArray = ["Never tires", "Better Toon-Ups", "Draws one Cog", "Helps most hurt", "Returns gags", "Gags hit more", "Cogs hit less"]
const _TREATS := 3
const _WIDE := 640.0
const _TALL := 440.0
const _ROW := 50.0
const _TRACK := Rect2(40.0, 306.0, 560.0, 34.0)
## How far along the track the paw gets in a second. A trick it knows well goes quicker.
const _SLOW := 0.62
const _QUICK := 0.95
## Half of the good part, and half of the perfect part in the middle of it.
const _GOOD := 0.13
const _GOOD_LAST := 0.085
const _PERFECT := 0.4
## How long a treat's score stays up before the paw sets off again.
const _LOOK_AT := 0.75
const _SAID: PackedStringArray = ["Missed!", "Good!", "Perfect!"]
const _INKS: Array[Color] = [Color(0.6, 0.6, 0.66), Color(0.25, 0.72, 0.32), Color(1.0, 0.72, 0.1)]

## The doodle in the yard that is being trained.
var pet: Node3D
var _card := Control.new()
var _portrait: _PORTRAIT
var _close: Button
var _train: Array[Button] = []
var _show: Array[Button] = []
var _toss: Button
var _again: Button
var _back: Button
var _page := "pick"
var _trick := 0
var _marks: Array[int] = []
var _spot := 0.5
var _paw := 0.0
var _way := 1.0
var _hold := 0.0
var _from := 0.0
var _shown := 0.0
var _k := 1.0
var _laid := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = _LOOK.ABOVE
	_card.name = "Card"
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.draw.connect(_paint)
	add_child(_card)
	_portrait = _PORTRAIT.new()
	_card.add_child(_portrait)
	_portrait.show_pet(_KENNEL.current().get("dna", []))
	_close = _BUTTON.make(_card, "no", "", _LOOK.RED, _leave.bind(-1), "Close")
	_close.name = "Close"
	for trick: int in NAMES.size():
		var lesson := _BUTTON.make(_card, "", "Train", TINTS[trick], _start.bind(trick))
		lesson.name = "Train%d" % trick
		_train.append(lesson)
		var ask := _BUTTON.make(_card, "", "Do It!", _LOOK.YELLOW.darkened(0.12), _leave.bind(trick), "Do this trick now. It heals the Toons nearby.")
		ask.name = "Show%d" % trick
		_show.append(ask)
	_toss = _BUTTON.make(_card, "", "Toss a Treat!", _LOOK.GREEN, _throw)
	_toss.name = "Toss"
	_toss.set("letters", 22.0)
	_again = _BUTTON.make(_card, "", "Train Again", _LOOK.GREEN, _start_again)
	_again.name = "Again"
	_back = _BUTTON.make(_card, "", "All Tricks", _LOOK.BLUE, _open.bind("pick"))
	_back.name = "Back"
	_open("pick")


func _known(trick: int) -> float:
	return float(pet.call("knows", trick)) if is_instance_valid(pet) else 0.0


func _open(page: String) -> void:
	_page = page
	_portrait.play(_trick if page == "play" else -1)
	for trick: int in NAMES.size():
		_train[trick].visible = page == "pick"
		_show[trick].visible = page == "pick"
		_train[trick].call("change", "", "Mastered" if _known(trick) >= 1.0 else "Train", TINTS[trick], _known(trick) >= 1.0)
	_toss.visible = page == "play"
	_again.visible = page == "done" and _known(_trick) < 1.0
	_back.visible = page == "done" or page == "play"
	_layout()


func _start(trick: int) -> void:
	_trick = trick
	_start_again()


func _start_again() -> void:
	_marks.clear()
	_from = _known(_trick)
	_shown = _from
	_paw = 0.0
	_way = 1.0
	_hold = 0.0
	_place_spot()
	_open("play")


func _place_spot() -> void:
	_spot = randf_range(0.28, 0.85)


## Half of how wide the good part is. It gets smaller as the doodle gets better.
func _reach() -> float:
	return lerpf(_GOOD, _GOOD_LAST, _from)


## 2 is perfect, 1 is good and 0 is a miss.
func mark_for(paw: float) -> int:
	var off := absf(paw - _spot)
	if off <= _reach() * _PERFECT:
		return 2
	return 1 if off <= _reach() else 0


func _throw() -> void:
	if _page != "play" or _hold > 0.0 or _marks.size() >= _TREATS:
		return
	_marks.append(mark_for(_paw))
	_hold = _LOOK_AT
	ToonGui.play_sfx(self, "res://assets/pets/sfx/%s.ogg" % ("jump" if _marks[-1] > 0 else "beg"))
	_card.queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(pet):
		_leave(-1)
		return
	if get_viewport().get_visible_rect().size != _laid:
		_layout()
	if _page == "play":
		if _hold > 0.0:
			_hold -= delta
			if _hold <= 0.0:
				_next_treat()
		else:
			_paw += _way * lerpf(_SLOW, _QUICK, _from) * delta
			if _paw >= 1.0 or _paw <= 0.0:
				_paw = clampf(_paw, 0.0, 1.0)
				_way = -_way
		_card.queue_redraw()
	elif _page == "done" and _shown < _known(_trick):
		_shown = minf(_shown + delta * 0.12, _known(_trick))
		_card.queue_redraw()


func _next_treat() -> void:
	if _marks.size() < _TREATS:
		_place_spot()
		return
	pet.call("practice", _trick, _marks)
	_open("done")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.is_action("ui_cancel"):
		_leave(-1)
	elif event.is_action("ui_accept") and _page == "play":
		_throw()
	else:
		return
	get_viewport().set_input_as_handled()


## A click anywhere tosses a treat, so nobody has to hunt for the button.
func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT and _page == "play":
		_throw()
		accept_event()


func _leave(trick: int) -> void:
	if is_queued_for_deletion():
		return
	finished.emit(trick)
	queue_free()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	_laid = view
	if view.y < 1.0:
		return
	_k = minf(_LOOK.step(view, _TALL + 40.0), view.x * 0.97 / _WIDE)
	_card.size = Vector2(_WIDE, _TALL) * _k
	_card.position = (view - _card.size) * 0.5 + Vector2(0.0, 8.0 * _k)
	_close.call("seat", _WIDE - 28.0, -14.0, 34.0, 34.0, _k)
	for trick: int in NAMES.size():
		var y := 74.0 + trick * _ROW
		_train[trick].call("seat", 446.0, y + 5.0, 92.0, 34.0, _k)
		_show[trick].call("seat", 542.0, y + 5.0, 78.0, 34.0, _k)
	var box := Rect2(16.0, 120.0, 176.0, 176.0) if _page == "pick" else Rect2(215.0, 46.0, 210.0, 210.0)
	_portrait.position = box.position * _k
	_portrait.size = box.size * _k
	_toss.call("seat", 200.0, 376.0, 240.0, 46.0, _k)
	if _page == "play":
		_back.call("seat", 16.0, 384.0, 110.0, 34.0, _k)
	else:
		_back.call("seat", 330.0 if _again.visible else 235.0, 380.0, 170.0, 42.0, _k)
	_again.call("seat", 140.0, 380.0, 170.0, 42.0, _k)
	_card.queue_redraw()


func _write(words: String, at: Vector2, letters: float, room: float, ink: Color, side := 0.5, edge := 0.0) -> void:
	_LOOK.ART.write(_card, words, at * _k, int(letters * _k), room * _k, ink, _LOOK.INK if edge > 0.0 else Color.TRANSPARENT, int(edge * _k), side)


## Five stars, filled as far as the doodle knows the trick.
static func stars(on: CanvasItem, at: Vector2, r: float, known: float) -> void:
	for star: int in 5:
		var hub := at + Vector2(star * r * 2.15, 0.0)
		var points := PackedVector2Array()
		for corner: int in 10:
			var turn := TAU * corner / 10.0 - PI * 0.5
			points.append(hub + Vector2(cos(turn), sin(turn)) * r * (1.0 if corner % 2 == 0 else 0.48))
		var full := known * 5.0 >= float(star) + 0.999
		on.draw_colored_polygon(points, _LOOK.YELLOW if full else Color(0.84, 0.82, 0.76))
		points.append(points[0])
		on.draw_polyline(points, _LOOK.ORANGE.darkened(0.3) if full else Color(0.6, 0.58, 0.54), maxf(r * 0.16, 1.0), true)


func _paint() -> void:
	var called := String(_KENNEL.current().get("name", ""))
	if called == "":
		called = "Your Doodle"
	_LOOK.ART.card(_card, Rect2(Vector2.ZERO, _card.size), 22.0 * _k, _LOOK.GREEN, 5.0 * _k)
	_LOOK.banner(_card, "Training %s" % called, Rect2(Vector2(150.0, -18.0) * _k, Vector2(340.0, 40.0) * _k), _LOOK.GREEN, _k)
	match _page:
		"pick":
			_paint_pick(called)
		"play":
			_paint_play(called)
		_:
			_paint_done(called)


func _paint_pick(called: String) -> void:
	_write("Pick a trick to work on.", Vector2(_WIDE * 0.5, 46.0), 18.0, 560.0, _LOOK.INK)
	_LOOK.ART.medal(_card, Vector2(104.0, 208.0) * _k, 88.0 * _k, _LOOK.GREEN.lightened(0.55))
	_write(called, Vector2(104.0, 318.0), 20.0, 180.0, _LOOK.INK)
	for trick: int in NAMES.size():
		var known := _known(trick)
		var y := 74.0 + trick * _ROW
		var tint := TINTS[trick]
		_LOOK.ART.shape(_card, Rect2(Vector2(204.0, y) * _k, Vector2(422.0, _ROW - 6.0) * _k), 11.0 * _k, tint.lightened(0.8), tint.lightened(0.55), tint.darkened(0.2), 1.5 * _k)
		_write(NAMES[trick], Vector2(216.0, y + 11.0), 18.0, 100.0, _LOOK.INK, 0.0)
		var heal := _HEALS[trick]
		_write("Heals %d" % roundi(lerpf(heal.x, heal.y, known)), Vector2(216.0, y + 25.0), 12.0, 100.0, Color(_LOOK.INK, 0.75), 0.0)
		_write(_SHORT[trick], Vector2(216.0, y + 37.0), 11.0, 104.0, tint.darkened(0.5), 0.0)
		stars(_card, Vector2(330.0, y + 14.0) * _k, 9.0 * _k, known)
		_LOOK.ART.bar(_card, Rect2(Vector2(322.0, y + 28.0) * _k, Vector2(112.0, 9.0) * _k), known, 0.0, tint)


func _paint_play(called: String) -> void:
	_write(NAMES[_trick], Vector2(110.0, 50.0), 26.0, 190.0, TINTS[_trick].darkened(0.15), 0.5, 5.0)
	_write("Toss a treat when the paw", Vector2(108.0, 90.0), 15.0, 196.0, _LOOK.INK)
	_write("is on the bright part!", Vector2(108.0, 110.0), 15.0, 196.0, _LOOK.INK)
	_LOOK.ART.medal(_card, Vector2(320.0, 151.0) * _k, 100.0 * _k, TINTS[_trick].lightened(0.55))
	_write("Treats", Vector2(530.0, 90.0), 16.0, 180.0, _LOOK.INK)
	for treat: int in _TREATS:
		_treat(Vector2(480.0 + treat * 50.0, 124.0), 19.0, _marks[treat] if treat < _marks.size() else -1)
	if _hold > 0.0 and not _marks.is_empty():
		var mark := _marks[-1]
		_write(_SAID[mark], Vector2(_WIDE * 0.5, 276.0), 28.0, 300.0, _INKS[mark].lightened(0.15), 0.5, 6.0)
	else:
		_write("Ready, %s?" % called if _marks.is_empty() else "Here comes another...", Vector2(_WIDE * 0.5, 276.0), 18.0, 400.0, _LOOK.INK)
	var rim := _LOOK.INK.lightened(0.15)
	_LOOK.ART.shape(_card, Rect2(_TRACK.position * _k, _TRACK.size * _k), 17.0 * _k, Color(0.8, 0.84, 0.93), Color(0.68, 0.73, 0.86), rim, 2.5 * _k)
	var good := _zone(_reach())
	_LOOK.ART.blob(_card, good, 9.0 * _k, _INKS[1].lightened(0.35), _INKS[1])
	var best := _zone(_reach() * _PERFECT)
	_LOOK.ART.blob(_card, best, 6.0 * _k, _LOOK.YELLOW.lightened(0.4), _INKS[2])
	_paw_print(Vector2(_TRACK.position.x + _TRACK.size.x * _paw, _TRACK.get_center().y), 23.0, TINTS[_trick])


func _zone(reach: float) -> Rect2:
	var left := maxf(_spot - reach, 0.0)
	var right := minf(_spot + reach, 1.0)
	return Rect2(Vector2(_TRACK.position.x + left * _TRACK.size.x, _TRACK.position.y + 4.0) * _k, Vector2((right - left) * _TRACK.size.x, _TRACK.size.y - 8.0) * _k)


func _paint_done(called: String) -> void:
	_LOOK.ART.medal(_card, Vector2(320.0, 151.0) * _k, 100.0 * _k, TINTS[_trick].lightened(0.55))
	for treat: int in _marks.size():
		_treat(Vector2(484.0 + treat * 50.0, 130.0), 19.0, _marks[treat])
	_write(NAMES[_trick], Vector2(110.0, 110.0), 26.0, 190.0, TINTS[_trick].darkened(0.15), 0.5, 5.0)
	stars(_card, Vector2(66.0, 146.0) * _k, 11.0 * _k, _shown)
	var known := _known(_trick)
	var words := "%s is getting better at it!" % called
	if known >= 1.0:
		words = "%s has mastered this trick!" % called
	elif _marks.count(2) == _TREATS:
		words = "Perfect timing! %s loved that!" % called
	_write(words, Vector2(_WIDE * 0.5, 280.0), 21.0, 580.0, _LOOK.INK)
	_LOOK.ART.bar(_card, Rect2(Vector2(110.0, 306.0) * _k, Vector2(420.0, 22.0) * _k), _shown, known - _shown, TINTS[_trick])
	_write("%d%%  (+%d%%)" % [roundi(known * 100.0), roundi((known - _from) * 100.0)], Vector2(_WIDE * 0.5, 348.0), 17.0, 300.0, _LOOK.INK)


## A bone. A mark less than zero has not been tossed yet.
func _treat(at: Vector2, r: float, mark: int) -> void:
	var tint := Color(0.97, 0.9, 0.74) if mark < 0 else _INKS[mark].lightened(0.2)
	for coat: int in 2:
		var ink := tint.darkened(0.5) if coat == 0 else tint
		var more := 2.0 if coat == 0 else 0.0
		_card.draw_line((at - Vector2(r * 0.5, 0.0)) * _k, (at + Vector2(r * 0.5, 0.0)) * _k, ink, (r * 0.45 + more * 2.0) * _k, true)
		for side: float in [-1.0, 1.0]:
			for high: float in [-1.0, 1.0]:
				_card.draw_circle((at + Vector2(side * r * 0.62, high * r * 0.26)) * _k, (r * 0.31 + more) * _k, ink, true, -1.0, true)


func _paw_print(at: Vector2, r: float, tint: Color) -> void:
	for coat: int in 2:
		var ink := Color.WHITE if coat == 0 else tint.darkened(0.2)
		var more := 3.0 if coat == 0 else 0.0
		_card.draw_circle((at + Vector2(0.0, r * 0.22)) * _k, (r * 0.5 + more) * _k, ink, true, -1.0, true)
		for toe: int in 4:
			var turn := lerpf(-1.05, 1.05, toe / 3.0)
			_card.draw_circle((at + Vector2(sin(turn) * r * 0.82, r * 0.22 - cos(turn) * r * 0.85)) * _k, (r * 0.22 + more) * _k, ink, true, -1.0, true)
