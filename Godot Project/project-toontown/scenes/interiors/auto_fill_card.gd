extends Control

## The card where a toon chooses how Auto-Fill shares out the pouch. Both gag
## screens open it over themselves.

signal fill_pressed

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _FILL := preload("res://scenes/interiors/auto_fill.gd")
const _BEANS := preload("res://scenes/toons/jellybeans.gd")
const _SIZE := Vector2(620.0, 524.0)

var loadout: ToonLoadout
var _chosen: Dictionary = {}
var _buys: Array = []
var _k := 1.0
var _home := Vector2.ZERO
var _board := Control.new()
var _order: _FORM.Picker
var _shares: Array[_FORM.Picker] = []
var _go := _FORM.Push.new("Fill Now", _FORM.GREEN)
var _back := _FORM.Push.new("Reset", _FORM.YELLOW)
var _done := _FORM.Push.new("Done", _FORM.BLUE)


func _init(pockets: ToonLoadout) -> void:
	loadout = pockets
	name = "AutoFillCard"
	mouse_filter = MOUSE_FILTER_STOP
	z_index = 60
	_chosen = _FILL.rules()
	_board.mouse_filter = MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	add_child(_board)
	_order = _FORM.Picker.new(_FORM.BLUE)
	_order.stepped.connect(_turn_order)
	add_child(_order)
	for track in ToonLoadout.TRACK_COUNT:
		var picker := _FORM.Picker.new(_FORM.BLUE)
		picker.stepped.connect(_turn_share.bind(track))
		picker.visible = loadout.track_open(track)
		add_child(picker)
		_shares.append(picker)
	_go.pressed.connect(func() -> void: fill_pressed.emit())
	_back.pressed.connect(_reset)
	_done.pressed.connect(queue_free)
	for button: Control in [_go, _back, _done]:
		add_child(button)


func _ready() -> void:
	get_viewport().size_changed.connect(_layout)
	_layout()
	refresh()


func _input(event: InputEvent) -> void:
	# Escape closes this card and leaves the shop open.
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		queue_free()


func _layout() -> void:
	var view := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = view
	_board.size = view
	_k = minf(view.y / 720.0, view.x / 700.0)
	_home = Vector2((view.x - _SIZE.x * _k) * 0.5, 70.0 * view.y / 720.0)
	_order.put(_area(Rect2(236.0, 62.0, 352.0, 34.0)), _px(18.0))
	for track in _shares.size():
		_shares[track].put(_area(Rect2(330.0, _line(track) + 5.0, 252.0, 30.0)), _px(16.0))
	_go.put(_area(Rect2(32.0, 462.0, 210.0, 46.0)), _px(21.0))
	_back.put(_area(Rect2(254.0, 462.0, 160.0, 46.0)), _px(18.0))
	_done.put(_area(Rect2(426.0, 462.0, 162.0, 46.0)), _px(20.0))
	_board.queue_redraw()


func _line(track: int) -> float:
	return 126.0 + float(track) * 42.0


func _area(area: Rect2) -> Rect2:
	return Rect2(_home + area.position * _k, area.size * _k)


func _px(tall: float) -> int:
	return maxi(roundi(tall * _k), 4)


## Works out again what a fill would buy, after a choice or a purchase.
func refresh() -> void:
	_buys = _FILL.plan(loadout, int(_BEANS.spendable()), _chosen)
	_order.say(_FILL.ORDER_NAMES[int(_chosen["order"])])
	for track in _shares.size():
		var share := int(_chosen["shares"][track])
		_shares[track].say(_FILL.SHARE_NAMES[share])
		_shares[track].ends(share == 0, share == _FILL.SHARE_NAMES.size() - 1)
	_go.disabled = _FILL.total(_buys) == 0
	_go.queue_redraw()
	_board.queue_redraw()


func _turn_order(by: int) -> void:
	_chosen["order"] = posmod(int(_chosen["order"]) + by, _FILL.ORDER_NAMES.size())
	_FILL.keep(_chosen)
	refresh()


func _turn_share(by: int, track: int) -> void:
	_chosen["shares"][track] = clampi(int(_chosen["shares"][track]) + by, 0, _FILL.SHARE_NAMES.size() - 1)
	_FILL.keep(_chosen)
	refresh()


func _reset() -> void:
	_chosen = _FILL.usual()
	_FILL.keep(_chosen)
	refresh()


func _draw_board() -> void:
	_board.draw_rect(Rect2(Vector2.ZERO, _board.size), Color(0.0, 0.0, 0.0, 0.45))
	_board.draw_set_transform(_home, 0.0, Vector2.ONE * _k)
	_ART.card(_board, Rect2(Vector2.ZERO, _SIZE), 28.0, _FORM.GREEN, 7.0)
	_FORM.ribbon(_board, "Auto-Fill", Vector2(_SIZE.x * 0.5, 22.0), 30, _FORM.GREEN)
	_ART.write(_board, "Buy first", Vector2(40.0, 79.0), 20, 190.0, _ART.INK, Color.TRANSPARENT, 0, 0.0)
	_ART.write(_board, "In your pouch", Vector2(238.0, 113.0), 14, 130.0, Color(_ART.INK, 0.7))
	_ART.write(_board, "Share of the pouch", Vector2(456.0, 113.0), 14, 200.0, Color(_ART.INK, 0.7))
	for track in ToonLoadout.TRACK_COUNT:
		var area := Rect2(28.0, _line(track), 564.0, 39.0)
		var open := loadout.track_open(track)
		var tint: Color = ToonLoadout.TRACK_COLORS[track] if open else Color(0.72, 0.74, 0.8)
		_ART.blob(_board, area, 12.0, tint.darkened(0.15), tint.darkened(0.35))
		_ART.blob(_board, area.grow(-2.0), 10.0, tint.lightened(0.35), tint)
		var middle := area.get_center().y
		if not open:
			_ART.write(_board, ToonLoadout.TRACK_NAMES[track], Vector2(96.0, middle), 19, 120.0, Color(0.4, 0.42, 0.5))
			_ART.write(_board, "You have not learned this track yet", Vector2(400.0, middle), 16, 360.0, Color(0.4, 0.42, 0.5))
			continue
		_ART.write(_board, ToonLoadout.TRACK_NAMES[track], Vector2(96.0, middle), 20, 120.0, Color.WHITE, tint.darkened(0.6), 5)
		var held := 0
		var more := 0
		for level in ToonLoadout.LAST_REGULAR + 1:
			held += loadout.count_of(track, level)
			more += int(_buys[track][level])
		var words := "%d  +%d" % [held, more] if more > 0 else str(held)
		_ART.write(_board, words, Vector2(238.0, middle), 20, 130.0, Color.WHITE, tint.darkened(0.6), 5)
	_ART.write(_board, _summary(), Vector2(_SIZE.x * 0.5, 440.0), 18, 540.0, _ART.INK)


func _summary() -> String:
	var amount := _FILL.total(_buys)
	if amount > 0:
		var after := "%d / %d" % [loadout.gag_count() + amount, loadout.pouch_size()]
		return "Buys %d %s for %d %s, for %s in all." % [amount, "gag" if amount == 1 else "gags", amount, "jellybean" if amount == 1 else "jellybeans", after]
	if loadout.pouch_full():
		return "Your pouch is full. These choices are kept for next time."
	if int(_BEANS.spendable()) <= 0:
		return "You are out of jellybeans. These choices are kept for next time."
	return "There is nothing to buy with these choices."
