extends "res://scenes/gui/bright_screen.gd"

## What is in the mailbox: everything that has arrived, and how long the rest will take.

signal taken(rentals: bool)
signal closed

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _PICTURE := preload("res://scenes/catalog/item_picture.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
const _BOW := preload("res://scenes/gifts/gift_bow.gd")
const _ROW := 82.0
## What happens to each kind of thing when it is taken out.
const _USE := {
	"clothing": "You'll put it on right away.", "accessory": "You'll put it on right away.",
	"gloves": "You'll put them on right away.",
	"emote": "Goes in your SpeedChat.", "phrase": "Goes in your SpeedChat.",
	"nametag": "Changes your name tag.", "furniture": "Goes in your attic.", "window": "Goes in your attic.",
	"wallpaper": "Goes on your walls.", "flooring": "Goes on your floor.", "moulding": "Goes on your walls.",
	"wainscoting": "Goes on your walls.", "pole": "Your new fishing rod.", "garden": "Use it from the Garden page.",
	"rental": "Starts counting down when you take it.", "house": "You move in right away.",
	"trick": "Teaches your doodle a trick.", "doodle": "Put it on at the dog house.",
}

var _ready_rows: Array = []
var _later: Array = []
var _scroll: ScrollContainer
var _list: VBoxContainer
var _rows: Array[Control] = []
var _take: Button
var _keep: Button
var _shut: Button


func _build() -> void:
	_ready_rows = _CLOSET.mail_rows()
	_later = _CLOSET.later_rows()
	var count := _ready_rows.size() + _later.size()
	wide = 600.0
	tall = 134.0 + clampf(count * (_ROW + 6.0), 190.0, 400.0)
	var booth := _BOOTH.new()
	add_child(booth)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	for item: Dictionary in _ready_rows + _later:
		var row := Control.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.draw.connect(_draw_row.bind(row, item))
		var picture := _PICTURE.new()
		picture.booth = booth
		row.add_child(picture)
		picture.show_item(item)
		_list.add_child(row)
		_rows.append(row)
	var rental := _ready_rows.any(func(item: Dictionary) -> bool: return String(item.get("kind", "")) == "rental")
	if not _ready_rows.is_empty():
		_take = BUTTON.make(card, "yes", "Take It" if _ready_rows.size() == 1 else "Take It All", LOOK.GREEN, _finish.bind(true, true))
	if rental and _ready_rows.size() > 1:
		_keep = BUTTON.make(card, "", "Save the Cannons for Later", LOOK.ORANGE, _finish.bind(true, false))
	_shut = BUTTON.make(card, "no", "Close", LOOK.RED, _escape)


func _seat() -> void:
	_scroll.position = Vector2(20.0, 66.0) * k
	_scroll.size = Vector2(wide - 36.0, tall - 134.0) * k
	_list.add_theme_constant_override("separation", int(6.0 * k))
	for row in _rows:
		row.custom_minimum_size = Vector2(0.0, _ROW * k)
		var picture := row.get_child(0) as Control
		picture.position = Vector2(10.0, 8.0) * k
		picture.size = Vector2(66.0, 66.0) * k
		row.queue_redraw()
	var line: Array[Button] = []
	var widths: Array[float] = []
	for pair: Array in [[_take, 150.0], [_keep, 236.0], [_shut, 116.0]]:
		if pair[0] != null:
			line.append(pair[0] as Button)
			widths.append(float(pair[1]))
	var all := 12.0 * (line.size() - 1)
	for one in widths:
		all += one
	var x := (wide - all) * 0.5
	for index in line.size():
		line[index].call("seat", x, tall - 56.0, widths[index], 40.0, k)
		x += widths[index] + 12.0


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Mailbox", LOOK.BLUE, k)
	if _rows.is_empty():
		var hub := Vector2(wide * 0.5, 146.0) * k
		var letter := Rect2(hub - Vector2(52.0, 34.0) * k, Vector2(104.0, 68.0) * k)
		LOOK.ART.blob(card, letter, 8.0 * k, SHEET.RIM, SHEET.RIM)
		LOOK.ART.blob(card, letter.grow(-3.0 * k), 6.0 * k, Color.WHITE, Color(0.93, 0.9, 0.82))
		card.draw_polyline(PackedVector2Array([letter.position + Vector2(5.0, 6.0) * k, hub + Vector2(0.0, 6.0) * k, Vector2(letter.end.x, letter.position.y) + Vector2(-5.0, 6.0) * k]), SHEET.RIM, 3.0 * k, true)
		put("You have no mail.", wide * 0.5, 208.0, 22.0, wide - 60.0)
		put("Call Clarabelle on the phone in your house to order something.", wide * 0.5, 234.0, 14.0, wide - 60.0)


func _draw_row(row: Control, item: Dictionary) -> void:
	var here := _ready_rows.has(item)
	SHEET.slot(row, Rect2(Vector2.ZERO, Vector2(row.size.x - 6.0 * k, row.size.y)), LOOK.GREEN if here else Color(0.8, 0.74, 0.64), k)
	var room := row.size.x - 220.0 * k
	LOOK.ART.write(row, _MODEL.title(item), Vector2(90.0, 28.0) * k, int(20.0 * k), room, LOOK.INK, Color.TRANSPARENT, 0, 0.0)
	var kind := String(item.get("kind", ""))
	var about := String(_USE.get(kind, "")) if here else _MODEL.kind_name(kind, item)
	if here and kind == "garden" and _MODEL.has_model(item):
		about = "Goes on your garden's statue spot."
	if String(item.get("gift_from", "")) != "":
		about = "A gift from %s!" % String(item["gift_from"])
		_BOW.draw(row, Vector2(70.0, 66.0) * k, 13.0 * k)
	LOOK.ART.write(row, about, Vector2(90.0, 54.0) * k, int(14.0 * k), room, SHEET.RIM, Color.TRANSPARENT, 0, 0.0)
	var at := Vector2(row.size.x - 68.0 * k, row.size.y * 0.5)
	var words := "Here!" if here else _wait(int(item.get("due", 0)) - int(Time.get_unix_time_from_system()))
	LOOK.banner(row, words, Rect2(at - Vector2(52.0, 16.0) * k, Vector2(104.0, 32.0) * k), LOOK.GREEN if here else LOOK.GREY, k * 0.72)


static func _wait(seconds: int) -> String:
	var minutes := maxi(ceili(seconds / 60.0), 1)
	if minutes < 60:
		return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]
	var hours := roundi(minutes / 60.0)
	return "%d hour%s" % [hours, "" if hours == 1 else "s"]


func _finish(take: bool, rentals: bool) -> void:
	if take:
		taken.emit(rentals)
	closed.emit()
	queue_free()


## Everything stays in the mailbox.
func _escape() -> void:
	_finish(false, false)
