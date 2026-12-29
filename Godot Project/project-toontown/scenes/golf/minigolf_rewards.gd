extends Control

## GolfRewardDialog. The box under the final score board. It goes through the
## new trophies, the cups, a tie that aiming time settled, everyone's place, and
## then the bests this golfer beat. Each card fades out before the next one.

signal finished

const _RECORDS := preload("res://scenes/golf/golf_records.gd")
const _SHEET := preload("res://scenes/shticker/book_sheet.gd")
const _BOX := preload("res://assets/gui/tutorial/dialog/dialog_box.png")
const _APPLAUSE := "res://assets/audio/sfx/KART_Applause_%d.ogg"
const _CUP_WORDS: PackedStringArray = ["10 Trophies won", "20 Trophies won", "30 Trophies won"]
const _MIDDLE := -0.6
const _TROPHY_TIME := 4.0
const _TIE_TIME := 7.0
const _PLACE_TIME := 8.0

var _cards: Array[Dictionary] = []
var _at := -1
var _age := 0.0
var _box: TextureRect
var _words: Label
var _trophy: Control
var _metal := Color.WHITE


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = TextureRect.new()
	_box.texture = _BOX
	_box.modulate = Color(1.0, 1.0, 0.75)
	_box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_box.stretch_mode = TextureRect.STRETCH_SCALE
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_words = Label.new()
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	_trophy = Control.new()
	_trophy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_trophy.draw.connect(_draw_trophy)
	add_child(_trophy)


## game is the finished round, slot is this golfer, and prize is what
## golf_records.gd just wrote down for them.
func start(game: Dictionary, slot: int, prize: Dictionary) -> void:
	var names: Array = game["names"]
	var prizes: Array = game["prizes"]
	var order: Array[int] = []
	for index: int in names.size():
		if index != slot:
			order.append(index)
	order.append(slot)
	var cups: Array[Dictionary] = []
	for index: int in order:
		var trophies: Array = prize.get("trophies", [])
		var won_cups: Array = prize.get("cups", [])
		if index != slot:
			var told: Array = prizes[index]
			trophies = _bits(int(told[0]), 30) if told.size() > 1 else []
			won_cups = _bits(int(told[1]), 3) if told.size() > 1 else []
		for trophy: int in trophies:
			_cards.append({
				"text": "%s receives the %s trophy!!" % [names[index], _RECORDS.trophy_text(trophy)],
				"time": _TROPHY_TIME, "fade": true, "trophy": trophy % 3,
			})
		for cup: int in won_cups:
			cups.append({
				"text": "%s receives the %s cup!!  Laff point boost!" % [names[index], _CUP_WORDS[cup]],
				"time": _TROPHY_TIME, "fade": true,
			})
	_cards.append_array(cups)
	var tie := int(game["tie_break"])
	if tie >= 0:
		_cards.append({"text": "%s wins the total aiming time tie breaker!!!" % names[tie], "time": _TIE_TIME, "fade": true})
	var ranks: Array = game["ranks"]
	_cards.append({
		"text": _places(names, ranks, game["aims"]), "time": _PLACE_TIME, "fade": false,
		"applause": int(ranks[slot]) if names.size() > 1 else 0,
	})
	for hole_id: int in prize.get("holes", []):
		_cards.append({
			"text": "%s scored a new hole best at %s!" % [names[slot], MiniGolfRules.hole_title(hole_id)],
			"time": _PLACE_TIME, "fade": true,
		})
	var course := int(prize.get("course", -1))
	if course >= 0:
		_cards.append({
			"text": "%s scored a new course best at %s!" % [names[slot], MiniGolfRules.course_title(course)],
			"time": _TROPHY_TIME, "fade": true,
		})
	_next()


func _bits(mask: int, count: int) -> Array:
	var out: Array = []
	for index: int in count:
		if mask & (1 << index):
			out.append(index)
	return out


func _places(names: Array, ranks: Array, aims: Array) -> String:
	var lines: PackedStringArray = ["Ranking:"]
	for place: int in range(1, names.size() + 1):
		for index: int in names.size():
			if int(ranks[index]) == place:
				lines.append("%d.  %s - %s" % [place, names[index], _clock(float(aims[index]))])
	return "\n".join(lines)


func _clock(time: float) -> String:
	var hundredths := int(time * 100.0)
	return "%d:%02d.%02d" % [floori(hundredths / 6000.0), floori(hundredths / 100.0) % 60, hundredths % 100]


func _next() -> void:
	_at += 1
	_age = 0.0
	if _at >= _cards.size():
		set_process(false)
		finished.emit()
		return
	var card := _cards[_at]
	_words.text = card["text"]
	_trophy.visible = card.has("trophy")
	if _trophy.visible:
		_metal = [_SHEET.BRONZE, _SHEET.SILVER, _SHEET.GOLD][int(card["trophy"])]
		_trophy.queue_redraw()
	var place := int(card.get("applause", 0))
	if place > 0:
		ToonGui.play_sfx(self, _APPLAUSE % clampi(place, 1, 4))
	layout()


func _process(delta: float) -> void:
	if _at < 0 or _at >= _cards.size():
		return
	_age += delta
	var card := _cards[_at]
	var along := clampf(_age / float(card["time"]), 0.0, 1.0)
	# easeIn holds the words up at first and lets go of them at the end.
	var shown := 1.0 - along * along if bool(card["fade"]) else 1.0
	_words.modulate.a = shown
	_trophy.modulate.a = shown
	if along >= 1.0:
		_next()


func layout() -> void:
	var view := get_viewport_rect().size
	ToonGui.place(_box, view, -0.02113 * 1.75, _MIDDLE - 0.03873 * 0.6, 1.1122 * 1.75, 1.1861 * 0.6)
	ToonGui.style_label(_words, Color.BLACK, maxi(roundi(0.03 * view.y), 8), Color.TRANSPARENT, 0)
	if _trophy.visible:
		ToonGui.place(_words, view, -0.22, _MIDDLE, 1.15, 0.5)
		ToonGui.place(_trophy, view, 0.58, _MIDDLE, 0.4, 0.4)
	else:
		ToonGui.place(_words, view, 0.0, _MIDDLE, 1.6, 0.54)


func _draw_trophy() -> void:
	_SHEET.cup(_trophy, Rect2(Vector2.ZERO, _trophy.size), _metal, true)
