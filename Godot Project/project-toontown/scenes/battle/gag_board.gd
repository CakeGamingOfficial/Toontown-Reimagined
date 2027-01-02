extends Control

## The toon's gags in the Gag Shop's style: a colored row for each track, and a
## button for each gag. The Shticker Book, the Home key and Tutorial Tom all show
## this one, and the shop draws its own rows with the same code.

signal pointed(track: int, level: int)
signal pressed(track: int, level: int)

const _ART := preload("res://scenes/shticker/card_art.gd")
const _BOX := preload("res://scenes/chat/toon_box.gd")
const _BLUE := Color(0.2, 0.55, 0.95)
const _RED := Color(0.88, 0.25, 0.25)
## The count of an organic gag.
const GROWN := Color(0.6, 1.0, 0.5)
const _GREY := Color(0.55, 0.58, 0.66)
const _OUTLINE := Color(0.05, 0.12, 0.28)
## The shop's row is 616 by 48, and the next one starts 52 below it.
const _ROW := Vector2(616.0, 48.0)
const _PITCH := 52.0
const _TRACKS := ToonLoadout.TRACK_COUNT
const _LEVELS := ToonLoadout.LEVEL_COUNT

var loadout: ToonLoadout
var deleting := false
## The words are a layer over the pictures.
var words := Control.new()
var _eyed := Vector2i(-1, -1)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	words.name = "Words"
	words.mouse_filter = MOUSE_FILTER_IGNORE
	words.draw.connect(_draw_words)
	add_child(words)
	mouse_exited.connect(_look_at.bind(Vector2i(-1, -1)))


func fit(area: Rect2) -> void:
	position = area.position
	size = area.size
	words.size = area.size
	refresh()


func refresh() -> void:
	queue_redraw()
	words.queue_redraw()


func row_area(track: int) -> Rect2:
	var tall := size.y / (_PITCH * (_TRACKS - 1) + _ROW.y)
	return Rect2(0.0, track * _PITCH * tall, size.x, _ROW.y * tall)


## Where a gag's button goes on its row.
static func well(row: Rect2, level: int) -> Rect2:
	var by := row.size / _ROW
	return Rect2(row.position + Vector2(150.0 + level * 66.0, 5.0) * by, Vector2(61.0, 38.0) * by)


func slot_center(track: int, level: int) -> Vector2:
	return get_global_transform_with_canvas() * well(row_area(track), level).get_center()


## A row without its words. `owned` leaves a hole for each gag the toon never had.
## Without it, the holes are the gags the toon can't use yet.
static func draw_row(on: CanvasItem, row: Rect2, track: int, pockets: ToonLoadout, owned := false) -> void:
	var by := row.size / _ROW
	var k := by.y
	var open := pockets != null and pockets.track_open(track)
	var tint: Color = ToonLoadout.TRACK_COLORS[track] if open else Color(0.72, 0.74, 0.8)
	var shade := Color(0.0, 0.0, 0.0, 0.18)
	_ART.blob(on, Rect2(row.position + Vector2(0.0, 3.0 * k), row.size), 14.0 * k, shade, shade)
	_ART.blob(on, row, 14.0 * k, tint.darkened(0.15), tint.darkened(0.35))
	_ART.blob(on, row.grow(-2.5 * k), 12.0 * k, tint.lightened(0.35), tint)
	if not open:
		return
	_ART.bar(on, _tube(row), float(pockets.experience_of(track)) / maxi(pockets.next_skill(track), 1), 0.0, _ART.GOLD)
	for level in _LEVELS:
		if not (pockets.unlocked(track, level) if owned else pockets.gag_usable(track, level)):
			_ART.blob(on, well(row, level), 10.0 * k, Color(0.0, 0.0, 0.0, 0.16), Color(0.0, 0.0, 0.0, 0.08))


static func draw_row_words(on: CanvasItem, row: Rect2, track: int, pockets: ToonLoadout) -> void:
	var by := row.size / _ROW
	var k := by.y
	var title: String = ToonLoadout.TRACK_NAMES[track]
	if pockets == null or not pockets.track_open(track):
		var dull := Color(0.4, 0.42, 0.5)
		_ART.write(on, title, row.position + Vector2(76.0, 24.0) * by, roundi(19.0 * k), 128.0 * by.x, dull)
		_ART.write(on, "You have not learned this track yet", row.position + Vector2(380.0, 24.0) * by, roundi(17.0 * k), 440.0 * by.x, dull)
		return
	var tint: Color = ToonLoadout.TRACK_COLORS[track]
	_ART.write(on, title, row.position + Vector2(76.0, 15.0) * by, roundi(19.0 * k), 128.0 * by.x, Color.WHITE, tint.darkened(0.6), maxi(roundi(5.0 * k), 2))
	var progress := "%d / %d" % [pockets.experience_of(track), maxi(pockets.next_skill(track), 1)]
	_ART.write(on, progress, _tube(row).get_center(), maxi(roundi(12.0 * k), 8), 116.0 * by.x, Color.WHITE, _ART.INK, maxi(roundi(4.0 * k), 2))


static func _tube(row: Rect2) -> Rect2:
	var by := row.size / _ROW
	return Rect2(row.position + Vector2(14.0, 28.0) * by, Vector2(124.0, 13.0) * by)


func _draw() -> void:
	if loadout == null or size.x < 1.0:
		return
	for track in _TRACKS:
		var row := row_area(track)
		draw_row(self, row, track, loadout, true)
		if not loadout.track_open(track):
			continue
		for level in _LEVELS:
			if loadout.unlocked(track, level):
				_draw_gag(well(row, level), track, level)


## Blue like the shop's buttons, and grey for a gag that has run out.
func _draw_gag(area: Rect2, track: int, level: int) -> void:
	var held := loadout.count_of(track, level) > 0
	var tint := _GREY if not held else (_RED if deleting else _BLUE)
	if held and _eyed == Vector2i(track, level):
		tint = tint.lightened(0.22)
	draw_style_box(_BOX.button(tint, Vector2.ZERO, area.size.y * 0.26), area)
	var picture := area.size.y * 0.86
	var at := area.get_center() - Vector2(picture * 0.5 + area.size.x * 0.065, picture * 0.5)
	draw_texture_rect(BattleMenu.icon_for(track, level), Rect2(at, Vector2.ONE * picture), false, Color.WHITE if held else Color(0.62, 0.62, 0.66))
	if loadout.is_organic(track, level):
		_ART.leaf(self, area.position + Vector2.ONE * area.size.y * 0.27, area.size.y * 0.44, not held)


func _draw_words() -> void:
	if loadout == null or size.x < 1.0:
		return
	for track in _TRACKS:
		var row := row_area(track)
		draw_row_words(words, row, track, loadout)
		if not loadout.track_open(track):
			continue
		for level in _LEVELS:
			if not loadout.unlocked(track, level):
				continue
			var area := well(row, level)
			var held := loadout.count_of(track, level)
			# A gag the toon has grown a tree for counts in green, and a quarter larger.
			var grown := loadout.is_organic(track, level)
			var ink := GROWN if grown else Color.WHITE
			var corner := area.end - Vector2(area.size.x * 0.09, area.size.y * 0.27)
			_ART.write(words, str(held), corner, maxi(roundi(area.size.y * (0.525 if grown else 0.42)), 8), area.size.x * 0.6, ink if held > 0 else Color(0.85, 0.85, 0.88), _OUTLINE, maxi(roundi(area.size.y * 0.11), 2), 1.0)


func _gag_at(at: Vector2) -> Vector2i:
	if loadout == null:
		return Vector2i(-1, -1)
	for track in _TRACKS:
		var row := row_area(track)
		if at.y < row.position.y or at.y > row.end.y:
			continue
		for level in _LEVELS:
			if well(row, level).has_point(at):
				return Vector2i(track, level)
	return Vector2i(-1, -1)


func _look_at(gag: Vector2i) -> void:
	if gag == _eyed:
		return
	_eyed = gag
	queue_redraw()
	pointed.emit(gag.x, gag.y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look_at(_gag_at((event as InputEventMouseMotion).position))
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		var gag := _gag_at(click.position)
		if click.pressed and click.button_index == MOUSE_BUTTON_LEFT and gag.x >= 0:
			accept_event()
			pressed.emit(gag.x, gag.y)
