extends Control

## Pond bingo. Everyone at the pier shares one 5 by 5 card. The center is free.
## A catch marks one matching square. The card type sets the win and the jackpot.

signal marked
signal paid(amount: int)

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _ROLL := preload("res://scenes/fishing/fish_roll.gd")
const _TANK := preload("res://scenes/fishing/fish_tank.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _NET := preload("res://scenes/net/toon_net.gd")
const _WIN := "res://assets/audio/sfx/MG_win.ogg"
# FishBingo.egg stamps. The genus numbers are BingoGlobals.FishButtonDict.
const _ICONS := {
	-1: preload("res://assets/gui/fishing/bingo/mickeyButton.png"),
	0: preload("res://assets/gui/fishing/bingo/BaloonFishButton.png"),
	2: preload("res://assets/gui/fishing/bingo/CatfishButton.png"),
	4: preload("res://assets/gui/fishing/bingo/ClownfishButton.png"),
	6: preload("res://assets/gui/fishing/bingo/FrozenfishButton.png"),
	8: preload("res://assets/gui/fishing/bingo/starfishButton.png"),
	10: preload("res://assets/gui/fishing/bingo/holyMackrelButton.png"),
	12: preload("res://assets/gui/fishing/bingo/DogfishButton.png"),
	14: preload("res://assets/gui/fishing/bingo/amoreEelButton.png"),
	16: preload("res://assets/gui/fishing/bingo/nursesharkButton.png"),
	18: preload("res://assets/gui/fishing/bingo/kingcrabButton.png"),
	20: preload("res://assets/gui/fishing/bingo/moonfishButton.png"),
	22: preload("res://assets/gui/fishing/bingo/pPlane21.png"),
	24: preload("res://assets/gui/fishing/bingo/poolsharkButton.png"),
	26: preload("res://assets/gui/fishing/bingo/BearacudaButton.png"),
	28: preload("res://assets/gui/fishing/bingo/troutButton.png"),
	30: preload("res://assets/gui/fishing/bingo/pianotunaButton.png"),
	32: preload("res://assets/gui/fishing/bingo/PBJfishButton.png"),
	34: preload("res://assets/gui/fishing/bingo/DevilrayButton.png"),
}

const _NAMES: PackedStringArray = ["Classic", "Four Corners", "Diagonals", "Three Way", "BLOCKOUT!"]
const _HOW: PackedStringArray = [
	"Mark any row down, across or diagonally to win.",
	"Mark all four corners to win.",
	"Mark both of the diagonals to win.",
	"Mark both diagonals and the middle row to win.",
	"Mark the entire card to win the huge jackpot!",
]
const _JACKPOT: Array[int] = [10, 20, 40, 80, 1000]
const _WAIT := 15
const _CYCLE := [155, 135, 195, 195, 105]
const _FREE := 12
## The card's shape, in the same steps its words and squares are measured in.
const _WIDE := 18.6
const _TALL := 27.6
## For Move Screen Items.
const PLAY_TALL := _TALL

const _FRAME: Array[Color] = [
	Color(1.0, 0.68, 0.12),
	Color(0.36, 0.78, 0.3),
	Color(0.5, 0.42, 0.98),
	Color(0.1, 0.52, 0.98),
	Color(0.92, 0.3, 0.86),
]
const _BALLS: Array[Color] = [Color(0.93, 0.32, 0.28), Color(1.0, 0.62, 0.1), Color(0.3, 0.76, 0.3), Color(0.22, 0.6, 0.96), Color(0.7, 0.4, 0.95)]

static var _saved: Dictionary = {}
static var _folded := false

var _zone := 0
var _key := ""
var _type := 0
var _phase := ""
var _left := 0
var _mask := 0
var _fish: Array = []
var _pending := {}
var _called := false
var _paid := false
## What the jackpot came to, with a boost.
var _prize := 0
var _shared_mask := -1
var _shared_called := false
var _shared_key := ""
var _blink := 0.0
var _px := 16.0
var _drawn := ""
var _cells: Array[Cell] = []
var _plate: _FORM.Push
var _fold: Fold
var _front: Control
var _confetti: Array[Dictionary] = []
var _party_age := 0.0


## One square: its fish, or the Mickey stamp once it is marked.
class Cell extends _FORM.Press:
	var fish: Texture2D
	var stamped := false
	var free := false
	var hot := false
	var counts := true
	var _hop: Tween

	func show_fish(picture: Texture2D, dye: Color, on: bool, center: bool, glow: bool, needed: bool) -> void:
		if fish == picture and tint == dye and stamped == on and free == center and hot == glow and counts == needed:
			return
		if on and not stamped and not center and is_visible_in_tree():
			if _hop != null:
				_hop.kill()
			scale = Vector2.ONE * 1.5
			_hop = create_tween()
			_hop.tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fish = picture
		tint = dye
		stamped = on
		free = center
		hot = glow
		counts = needed
		queue_redraw()

	func _draw() -> void:
		var area := Rect2(Vector2.ZERO, size)
		var bend := size.x * 0.16
		if stamped:
			var dye := _FORM.YELLOW if free else tint
			_ART.shape(self, area, bend, dye.lightened(0.4), dye, _FORM.INK, size.x * 0.05)
			var hub := size * Vector2(0.5, 0.57)
			for ear: float in [-1.0, 1.0]:
				draw_circle(hub + Vector2(ear * 0.215, -0.235) * size.x, size.x * 0.145, _FORM.INK, true, -1.0, true)
			draw_circle(hub, size.x * 0.235, _FORM.INK, true, -1.0, true)
			return
		var glow := hot or (lit() and not disabled)
		_ART.shape(self, area, bend, Color.WHITE, _FORM.YELLOW.lightened(0.35) if glow else Color.WHITE, _FORM.RED if glow else _FORM.INK, size.x * (0.1 if glow else 0.04))
		if fish != null:
			# The old stamps carry a dark border, which stays out of the picture.
			draw_texture_rect_region(fish, area.grow(-size.x * 0.09), Rect2(3.0, 3.0, 54.0, 54.0), Color.WHITE if counts or not disabled else Color(1.0, 1.0, 1.0, 0.55))
		if not counts and disabled:
			_ART.blob(self, area.grow(-size.x * 0.03), bend, Color(0.45, 0.47, 0.6, 0.28), Color(0.45, 0.47, 0.6, 0.28))


## The round button that puts the card away and brings it back.
class Fold extends _FORM.Press:
	var up := false

	func _draw() -> void:
		var hub := size * 0.5
		var wide := minf(size.x, size.y) * 0.45
		_ART.medal(self, hub, wide * (0.94 if sunk() else 1.0), _FORM.BLUE.lightened(0.25) if lit() else _FORM.BLUE)
		var way := -1.0 if up else 1.0
		draw_colored_polygon(PackedVector2Array([hub + Vector2(0.0, way * wide * 0.42), hub + Vector2(-wide * 0.46, -way * wide * 0.3), hub + Vector2(wide * 0.46, -way * wide * 0.3)]), Color.WHITE)


func open(zone: int) -> void:
	_zone = zone


func note_catch(genus: int, species: int) -> void:
	if not visible or _phase != "play" or _called:
		return
	_pending = {"genus": genus, "species": species, "boot": genus < 0}
	_paint()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for index: int in 25:
		var square := Cell.new()
		square.pressed.connect(_press_cell.bind(index))
		add_child(square)
		_cells.append(square)
	_plate = _FORM.Push.new("BINGO!", _FORM.RED)
	_plate.pressed.connect(_press_bingo)
	add_child(_plate)
	_fold = Fold.new("", _FORM.BLUE)
	_fold.pressed.connect(_press_fold)
	add_child(_fold)
	_front = Control.new()
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_party)
	add_child(_front)
	visible = false


func _process(delta: float) -> void:
	_blink += delta
	if not _confetti.is_empty():
		_party_age += delta
		if _party_age > 2.4:
			_confetti.clear()
		_front.queue_redraw()
	if not _live():
		visible = false
		_pending = {}
		return
	visible = true
	var place := _place()
	var key := "%d:%d:%d" % [_zone, int(place["hour"]), int(place["index"])]
	if key != _key or String(place["phase"]) != _phase:
		_key = key
		_phase = String(place["phase"])
		_type = int(place["type"])
		_pending = {}
		if _phase == "play":
			_deal()
		_paint()
	_left = int(place["left"])
	_adopt()
	_paint()


func _live() -> bool:
	return _HOLIDAYS.event_on("bingo")


## Everyone follows the host's clock, so toons on one pond share the same card.
func _place() -> Dictionary:
	var now := int(_NET.now())
	var hour := int(now / 3600)
	var second := now % 3600
	if second >= 55 * 60:
		return {"phase": "break", "left": 3600 - second, "type": 0, "index": -1, "hour": hour}
	var cursor := second
	var index := 0
	while true:
		var type := index % 5
		var span: int = _CYCLE[type]
		if cursor < span:
			var wait_left := _WAIT - cursor
			if wait_left > 0:
				return {"phase": "wait", "left": wait_left, "type": type, "index": index, "hour": hour}
			return {"phase": "play", "left": span - cursor, "type": type, "index": index, "hour": hour}
		cursor -= span
		index += 1
		if index > 40:
			return {"phase": "break", "left": 1, "type": 0, "index": -1, "hour": hour}
	return {"phase": "break", "left": 1, "type": 0, "index": -1, "hour": hour}


func _deal() -> void:
	var rng := RandomNumberGenerator.new()
	var parts := _key.split(":")
	var the_seed := int(parts[0]) * 17 + int(parts[1]) * 1000003 + int(parts[2]) * 97
	rng.seed = the_seed
	var fish: Array = _ROLL.genera(_zone)
	var empty := 24 - fish.size()
	var rod := 0
	for _fill in maxi(empty, 0):
		var caught: Array = _ROLL.seeded_fish(_zone, rod, rng)
		if caught.is_empty() and not fish.is_empty():
			caught = (fish[0] as Array).duplicate()
		if not caught.is_empty():
			fish.append(caught)
		rod = (rod + 1) % 5
	_fish = []
	for index in 25:
		if index == _FREE:
			_fish.append({"free": true, "genus": -1})
		elif fish.is_empty():
			_fish.append({"free": false, "genus": 0, "species": 0})
		else:
			var choice := rng.randi() % fish.size()
			var row: Array = fish[choice]
			fish.remove_at(choice)
			_fish.append({"free": false, "genus": int(row[0]), "species": int(row[1])})
	var kept: Dictionary = _saved.get(_key, {})
	_mask = int(kept.get("mask", 1 << _FREE)) | (1 << _FREE)
	_called = bool(kept.get("called", false))
	_paid = bool(kept.get("paid", false))


func _adopt() -> void:
	if _phase != "play" or _key == "":
		return
	var state: Dictionary = _NET.latest("bingo:" + _key)
	if not state.is_empty():
		_mask = _mask | int(state.get("mask", 0))
		if bool(state.get("called", false)):
			_called = true
	if _called:
		_pay()
	if not _NET.is_authority():
		return
	if _mask == _shared_mask and _called == _shared_called and _key == _shared_key:
		return
	_shared_mask = _mask
	_shared_called = _called
	_shared_key = _key
	_NET.publish("bingo:" + _key, {"mask": _mask, "called": _called})


func _press_cell(index: int) -> void:
	if _phase != "play" or _called or _pending.is_empty() or index == _FREE:
		return
	if (_mask & (1 << index)) != 0:
		return
	var cell: Dictionary = _fish[index]
	var boot := bool(_pending.get("boot", false))
	if not boot and int(cell.get("genus", -2)) != int(_pending.get("genus", -3)):
		return
	_mask |= 1 << index
	_pending = {}
	_save()
	marked.emit()
	_paint()


func _press_bingo() -> void:
	if _phase != "play" or _called or not _won():
		return
	_called = true
	_save()
	_pay()
	_paint()


## What this card pays, before a Toon's own boost.
func _jackpot() -> int:
	return _JACKPOT[_type] * _HOLIDAYS.double_beans()


func _pay() -> void:
	if _paid:
		return
	_paid = true
	_save()
	celebrate()
	_prize = _BEANS.boosted(_jackpot())
	paid.emit(_jackpot())


func _save() -> void:
	if _key == "":
		return
	_saved[_key] = {"mask": _mask, "called": _called, "paid": _paid}


func _won() -> bool:
	if _type == 1:
		return _marked(0) and _marked(4) and _marked(20) and _marked(24)
	if _type == 2:
		return _fdiag() and _bdiag()
	if _type == 3:
		return _row(2) and _fdiag() and _bdiag()
	if _type == 4:
		for row in 5:
			if not _row(row):
				return false
		return true
	for line in 5:
		if _row(line) or _col(line):
			return true
	return _fdiag() or _bdiag()


func _row(row: int) -> bool:
	for col in 5:
		if not _marked(row * 5 + col):
			return false
	return true


func _col(col: int) -> bool:
	for row in 5:
		if not _marked(row * 5 + col):
			return false
	return true


func _fdiag() -> bool:
	for step in 5:
		if not _marked(step * 6):
			return false
	return true


func _bdiag() -> bool:
	for step in 5:
		if not _marked(step * 4 + 4):
			return false
	return true


func _marked(index: int) -> bool:
	return (_mask & (1 << index)) != 0


func _time_text() -> String:
	var minutes := int(_left / 60)
	var seconds := _left % 60
	return "%d:%02d" % [minutes, seconds]


func _matches(cell: Dictionary) -> bool:
	if bool(cell.get("free", false)) or _pending.is_empty():
		return false
	if bool(_pending.get("boot", false)):
		return true
	return int(cell.get("genus", -2)) == int(_pending.get("genus", -3))


## Puts the card away so it cannot hide a fish. A strip with the clock stays.
func _press_fold() -> void:
	_folded = not _folded
	_drawn = ""
	_paint()


## The squares that win on this card. Any line wins the Classic, so its picture takes turns.
func _goal(turn: int) -> int:
	var goal := 0
	for index: int in 25:
		var down := index % 6 == 0
		var up := index % 4 == 0 and index > 0 and index < 24
		var on := true
		match _type:
			0:
				on = [int(index / 5.0) == 2, index % 5 == 2, down, up][turn % 4]
			1:
				on = index == 0 or index == 4 or index == 20 or index == 24
			2:
				on = down or up
			3:
				on = down or up or int(index / 5.0) == 2
		if on:
			goal |= 1 << index
	return goal


func _hint() -> String:
	if _called:
		return "Bingo! You won %d jellybeans!" % (_prize if _prize > 0 else _jackpot())
	if _pending.is_empty():
		return _HOW[_type]
	if bool(_pending.get("boot", false)):
		return "An old boot! Mark any square you like."
	var open := false
	for index: int in _fish.size():
		open = open or (_matches(_fish[index]) and not _marked(index))
	return "Click a flashing square!" if open else "That fish isn't on the card. Try again!"


func _paint() -> void:
	var playing := _phase == "play"
	var ready := playing and _won() and not _called
	var flash := playing and not _pending.is_empty() and not _called
	var view := get_viewport_rect().size
	# The card is only drawn again when something on it is different.
	var beat := int(_blink * 8.0) if ready or flash else int(_blink)
	var now := "%s %d %d %d %s %s %s %s %d %s %d" % [_phase, _type, _left, _mask, _called, _pending, view, _UI.size_up(), beat, _key, _jackpot()]
	if now == _drawn:
		return
	_drawn = now
	_arrange(view)
	_plate.visible = ready and not _folded
	_plate.recolor(_FORM.RED if beat % 4 < 2 else _FORM.YELLOW)
	var goal := _goal(0)
	for index: int in _cells.size():
		var square := _cells[index]
		square.visible = playing and not _folded
		if not square.visible or index >= _fish.size():
			continue
		var spot: Dictionary = _fish[index]
		var genus := int(spot.get("genus", -1))
		var marked := _marked(index) or bool(spot.get("free", false))
		var wanted := flash and not marked and _matches(spot)
		square.disabled = not wanted
		square.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if wanted else Control.CURSOR_ARROW
		square.tooltip_text = "Free Space" if index == _FREE else _TANK.species_name(genus, 0)
		square.show_fish(_ICONS.get(genus) as Texture2D, _FRAME[_type], marked, index == _FREE, wanted and beat % 4 < 2, _type == 0 or (goal & (1 << index)) != 0)
	queue_redraw()


## Above the bucket, on the right. The Help and Exit buttons move up in a squarer
## window, and the card then stays to the left of them.
func _arrange(view: Vector2) -> void:
	var usual := home(view, 3.6 if _folded else (_TALL if _phase == "play" else 21.0))
	_px = usual.size.x / _WIDE
	size = usual.size
	position = _UI.moved("bingo", usual.position, size, view)
	var each := 3.36 * _px
	for index: int in _cells.size():
		var square := _cells[index]
		square.size = Vector2.ONE * (each - _px * 0.18)
		square.position = Vector2((size.x - each * 5.0) * 0.5 + index % 5 * each, _px * 7.1 + int(index / 5.0) * each) + Vector2.ONE * _px * 0.09
		square.pivot_offset = square.size * 0.5
	_plate.put(Rect2(_px * 2.2, _px * 24.15, size.x - _px * 4.4, _px * 2.9), int(_px * 2.0))
	_fold.put(Rect2(size.x - _px * 2.1, -_px * 0.9, _px * 2.7, _px * 2.7), int(_px))
	_fold.up = _folded
	_front.size = size


func _draw() -> void:
	var mid := size.x * 0.5
	var tint := _FRAME[_type]
	_ART.card(self, Rect2(Vector2.ZERO, size), _px * 1.3, tint, _px * 0.4)
	if _type == 4 and _phase == "play" and _won() and not _folded:
		_bulbs()
	_FORM.ribbon(self, "Fish Bingo" if _phase == "break" else _NAMES[_type], Vector2(mid - _px * 0.5, _px * 0.15), int(_px * 1.7), tint.darkened(0.12))
	if _folded:
		_clock(Vector2(mid, _px * 2.35), _px * 1.2)
		return
	if _phase != "play":
		_draw_wait(mid, tint)
		return
	# What it pays, how to win, and how long is left.
	_ART.shape(self, Rect2(_px * 0.9, _px * 1.75, _px * 5.9, _px * 2.5), _px * 0.9, Color.WHITE, _FORM.YELLOW.lightened(0.6), _FORM.YELLOW.darkened(0.1), _px * 0.2)
	_bean(Vector2(_px * 2.1, _px * 3.0), _px * 0.85)
	_ART.write(self, str(_BEANS.boosted(_jackpot())), Vector2(_px * 4.8, _px * 3.0), int(_px * 1.65), _px * 3.6, Color.WHITE, _FORM.INK, int(_px * 0.42))
	_pattern(Rect2(mid - _px * 1.3, _px * 1.7, _px * 2.6, _px * 2.6), tint)
	_clock(Vector2(size.x - _px * 3.9, _px * 3.0), _px * 1.25)
	for column: int in 5:
		var hub := Vector2(mid + (column - 2) * 3.36 * _px, _px * 5.75)
		_ball(hub, _px * 1.2, _BALLS[column], "BINGO"[column])
	_ART.shape(self, Rect2(mid - _px * 8.55, _px * 6.95, _px * 17.1, _px * 17.1), _px * 0.7, tint.darkened(0.25), tint.darkened(0.45), _FORM.INK, _px * 0.14)
	if not _plate.visible:
		_lines(_hint(), Vector2(mid, _px * 25.6), _px * 1.08, size.x - _px * 1.6)


## Between games: the next card, what it takes to win it, and the wait.
func _draw_wait(mid: float, tint: Color) -> void:
	var resting := _phase == "break"
	_ART.write(self, "Bingo is taking a break!" if resting else "Next game starts in", Vector2(mid, _px * 3.0), int(_px * 1.3), size.x - _px * 1.6, _FORM.INK)
	_clock(Vector2(mid, _px * 5.6), _px * 1.7)
	if resting:
		for column: int in 5:
			_ball(Vector2(mid + (column - 2) * 3.2 * _px, _px * (10.6 + sin(_blink + column) * 0.35)), _px * 1.45, _BALLS[column], "BINGO"[column])
		_lines("New cards come out at the top of the hour. Keep fishing!", Vector2(mid, _px * 16.2), _px * 1.2, size.x - _px * 2.0)
		return
	_pattern(Rect2(mid - _px * 3.6, _px * 7.7, _px * 7.2, _px * 7.2), tint)
	_lines(_HOW[_type], Vector2(mid, _px * 16.6), _px * 1.15, size.x - _px * 1.8)
	_bean(Vector2(mid - _px * 4.2, _px * 19.2), _px * 0.8)
	_ART.write(self, "Win %d!" % _BEANS.boosted(_jackpot()), Vector2(mid + _px * 0.9, _px * 19.2), int(_px * 1.55), _px * 8.0, Color.WHITE, _FORM.INK, int(_px * 0.42))


func _lines(words: String, middle: Vector2, px: float, room: float) -> void:
	var lines := ToonGui.wrap_words(ToonGui.font(), words, int(px), room).split("\n")
	var y := middle.y - (lines.size() - 1) * px * 0.62
	for line: String in lines:
		_ART.write(self, line, Vector2(middle.x, y), int(px), room, _FORM.INK)
		y += px * 1.24


## The time, in a pill that turns red for the last ten seconds of a game.
func _clock(at: Vector2, px: float) -> void:
	var hurry := _phase == "play" and _left <= 10
	var area := Rect2(at - Vector2(px * 2.35, px), Vector2(px * 4.7, px * 2.0))
	var dye := _FORM.RED if hurry else _FORM.BLUE
	_ART.shape(self, area, px * 0.7, dye.lightened(0.35), dye, _FORM.INK, px * 0.14)
	_ART.write(self, _time_text(), at, int(px * 1.4), px * 4.2, Color.WHITE, _FORM.INK, int(px * 0.36))


## A little card with the winning squares filled in.
func _pattern(area: Rect2, tint: Color) -> void:
	_ART.shape(self, area, area.size.x * 0.12, tint.darkened(0.2), tint.darkened(0.4), _FORM.INK, area.size.x * 0.04)
	var goal := _goal(int(_blink))
	var each := area.size.x * 0.9 / 5.0
	for index: int in 25:
		var spot := Rect2(area.position + Vector2.ONE * area.size.x * 0.05 + Vector2(index % 5, int(index / 5.0)) * each, Vector2.ONE * each).grow(-each * 0.09)
		var on := (goal & (1 << index)) != 0
		_ART.blob(self, spot, each * 0.2, _FORM.YELLOW.lightened(0.45) if on else Color(1.0, 1.0, 1.0, 0.4), _FORM.YELLOW if on else Color(1.0, 1.0, 1.0, 0.28))


func _ball(hub: Vector2, wide: float, dye: Color, letter: String) -> void:
	draw_circle(hub, wide, _FORM.INK, true, -1.0, true)
	draw_circle(hub, wide * 0.89, dye, true, -1.0, true)
	draw_circle(hub - Vector2(0.0, wide * 0.3), wide * 0.5, Color(dye.lightened(0.45), 0.8), true, -1.0, true)
	_ART.write(self, letter, hub, int(wide * 1.5), wide * 2.0, Color.WHITE, _FORM.INK, int(wide * 0.4))


func _bean(at: Vector2, wide: float) -> void:
	for layer: int in 2:
		var fat := wide * (0.18 if layer == 0 else 0.0)
		draw_set_transform(at, -0.45)
		var dye := _FORM.INK if layer == 0 else Color(1.0, 0.36, 0.55)
		_ART.blob(self, Rect2(-wide, -wide * 0.6, wide * 2.0, wide * 1.2).grow(fat), wide * 0.6 + fat, dye, dye)
	var shine := Color(1.0, 1.0, 1.0, 0.75)
	_ART.blob(self, Rect2(-wide * 0.6, -wide * 0.4, wide, wide * 0.28), wide * 0.14, shine, shine)
	draw_set_transform(Vector2.ZERO)


## Marquee lights chase around a finished Blockout card.
func _bulbs() -> void:
	var step := int(_blink * 8.0)
	var count := 40
	var round := (size.x + size.y) * 2.0
	for bulb: int in count:
		var along := round * bulb / count
		var at := Vector2(along, 0.0)
		if along > size.x * 2.0 + size.y:
			at = Vector2(0.0, round - along)
		elif along > size.x + size.y:
			at = Vector2(size.x * 2.0 + size.y - along, size.y)
		elif along > size.x:
			at = Vector2(size.x, along - size.x)
		at = at.clamp(Vector2.ONE * _px * 0.2, size - Vector2.ONE * _px * 0.2)
		var on := (bulb + step) % 3 == 0
		draw_circle(at, _px * 0.42, _FORM.INK, true, -1.0, true)
		draw_circle(at, _px * 0.32, Color(1.0, 1.0, 0.75) if on else Color(1.0, 0.6, 0.1), true, -1.0, true)


## Jellybeans fly out of a winning card.
func celebrate() -> void:
	_confetti.clear()
	for bit: int in 46:
		_confetti.append({"way": Vector2(randf_range(-15.0, 15.0), randf_range(-34.0, -14.0)), "from": Vector2(randf_range(0.15, 0.85), randf_range(0.3, 0.7)), "dye": _BALLS[bit % 5], "turn": randf_range(-6.0, 6.0)})
	_party_age = 0.0
	ToonGui.play_sfx(self, _WIN)


func _draw_party() -> void:
	if _confetti.is_empty():
		return
	var fade := clampf((2.4 - _party_age) / 0.6, 0.0, 1.0)
	for bit: Dictionary in _confetti:
		var way: Vector2 = bit["way"]
		var at: Vector2 = (bit["from"] as Vector2) * size + (way * _party_age + Vector2(0.0, 22.0 * _party_age * _party_age)) * _px
		var dye := Color(bit["dye"] as Color, fade)
		_front.draw_set_transform(at, float(bit["turn"]) * _party_age)
		_ART.blob(_front, Rect2(-_px * 0.55, -_px * 0.33, _px * 1.1, _px * 0.66), _px * 0.33, dye.lightened(0.35), dye)
	_front.draw_set_transform(Vector2.ZERO)


## How much larger Handheld Mode draws the dock. The exit button, 1.256 from the
## middle, has to stay in the window.
## Where the card sits until it is moved, when it is this many squares tall.
static func home(view: Vector2, tall: float) -> Rect2:
	var half := view.y * 0.5
	var big := dock_size(view)
	var foot := half * (1.0 - (-1.0 + 0.42 * big))
	var px := minf(half * 0.86 * big, foot - half * (0.05 + 0.37 * maxf(_UI.size_up(), 1.0))) / _TALL
	var box := Vector2(_WIDE, tall) * px
	var reach := view.x / view.y
	var right := minf(1.24 * big, reach - 0.03) if reach >= 1.55 else 1.08 * big
	return Rect2(Vector2(view.x * 0.5 + right * half - box.x, foot - box.y), box)


static func dock_size(view: Vector2) -> float:
	return maxf(minf(_UI.size_up(), (view.x / view.y - 0.02) / 1.256), 1.0)
