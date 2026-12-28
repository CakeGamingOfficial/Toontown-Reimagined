extends Control

## A small card with the Throw and Squirt rows. It slides up while Tom hands over the
## gags, so each one can be seen going into its place without leaving the counter.

const _BOARD := preload("res://scenes/battle/gag_board.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _TRACKS: Array[int] = [ToonLoadout.THROW, ToonLoadout.SQUIRT]

var _loadout: ToonLoadout
var _words := Control.new()
var _new_gag := Vector2i(-1, -1)
var _flash := 0.0
var _shown := 0.0


func setup(loadout: ToonLoadout) -> void:
	_loadout = loadout
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 35
	_words.mouse_filter = MOUSE_FILTER_IGNORE
	_words.draw.connect(_draw_words)
	add_child(_words)
	_place()


func slide(shown: bool) -> void:
	var move := create_tween().set_trans(Tween.TRANS_BACK if shown else Tween.TRANS_SINE)
	move.set_ease(Tween.EASE_OUT if shown else Tween.EASE_IN)
	move.tween_property(self, "_shown", 1.0 if shown else 0.0, 0.4 if shown else 0.25)
	await move.finished


## The middle of a gag's place, on the screen, once the card has finished sliding.
func slot_center(track: int, level: int) -> Vector2:
	_place()
	return position + _BOARD.well(_row(track), level).get_center()


## The place lights up as its gag drops in.
func land(track: int, level: int) -> void:
	_new_gag = Vector2i(track, level)
	_flash = 1.0
	create_tween().tween_property(self, "_flash", 0.0, 0.6)


func _process(_delta: float) -> void:
	_place()
	queue_redraw()
	_words.queue_redraw()


func _place() -> void:
	var view := get_viewport_rect().size
	var wide := minf(view.y * 1.0, view.x * 0.8)
	size = Vector2(wide, wide * 0.2)
	_words.size = size
	position = Vector2((view.x - wide) * 0.5, lerpf(view.y * 1.03, view.y * 0.975 - size.y, _shown))


func _row(track: int) -> Rect2:
	var edge := size.y * 0.13
	var wide := size.x - edge * 2.0
	var tall := size.y * 0.35
	return Rect2(edge, edge + _TRACKS.find(track) * tall * 1.1, wide, tall)


func _draw() -> void:
	if _loadout == null or _shown <= 0.0:
		return
	_ART.card(self, Rect2(Vector2.ZERO, size), size.y * 0.16, Color(0.3, 0.6, 0.95), size.y * 0.045)
	for track: int in _TRACKS:
		var row := _row(track)
		_BOARD.draw_row(self, row, track, _loadout, true)
		for level: int in ToonLoadout.LEVEL_COUNT:
			if _loadout.count_of(track, level) <= 0:
				continue
			var fresh := _flash if _new_gag == Vector2i(track, level) else 0.0
			var area := _BOARD.well(row, level).grow(size.y * 0.05 * fresh)
			draw_style_box(_BOX.button(Color(0.2, 0.55, 0.95).lerp(_ART.GOLD, fresh), Vector2.ZERO, area.size.y * 0.26), area)
			var side := area.size.y * 0.86
			var at := area.get_center() - Vector2(side * 0.5 + area.size.x * 0.065, side * 0.5)
			draw_texture_rect(BattleMenu.icon_for(track, level), Rect2(at, Vector2.ONE * side), false)


func _draw_words() -> void:
	if _loadout == null or _shown <= 0.0:
		return
	for track: int in _TRACKS:
		var row := _row(track)
		_BOARD.draw_row_words(_words, row, track, _loadout)
		for level: int in ToonLoadout.LEVEL_COUNT:
			var held := _loadout.count_of(track, level)
			if held > 0:
				var area := _BOARD.well(row, level)
				var corner := area.end - Vector2(area.size.x * 0.09, area.size.y * 0.27)
				_ART.write(_words, str(held), corner, maxi(roundi(area.size.y * 0.42), 8), area.size.x * 0.6, Color.WHITE, _ART.INK, maxi(roundi(area.size.y * 0.11), 2), 1.0)
