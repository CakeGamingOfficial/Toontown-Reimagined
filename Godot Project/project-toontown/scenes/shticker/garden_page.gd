extends Control

## GardenPage. Basket, Album, Trophies, and Specials. A new toon has the tin
## shovel, the small watering can, an empty basket of 20, and every album
## name still "????".

const _GARDEN := preload("res://scenes/estate/garden.gd")
const _BASKET := preload("res://assets/gui/shticker/flower_basket.png")
const _ALBUM := preload("res://assets/gui/shticker/fishing/album.png")
const _CASE := preload("res://assets/gui/shticker/fishing/trophy_case.png")
const _TAB := preload("res://assets/gui/shticker/fishing/page_tab.png")
const _OK_UP := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_UP.png")
const _OK_DOWN := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_DN.png")
const _OK_HOVER := preload("res://assets/gui/tutorial/dialog/ChtBx_OKBtn_Rllvr.png")
const _SCROLL_UP := preload("res://assets/gui/friends/FndsLst_ScrollUp.png")
const _SCROLL_DOWN := preload("res://assets/gui/friends/FndsLst_ScrollDN.png")
const _SCROLL_HOVER := preload("res://assets/gui/friends/FndsLst_ScrollUp_Rllvr.png")

const _TITLES: PackedStringArray = ["Flower Basket", "Flower Album", "Gardening Trophies", "Gardening Specials"]
const _TAB_TEXT: PackedStringArray = ["Basket", "Album", "Trophies", "Specials"]
const _SHOVEL: PackedStringArray = ["Tin", "Bronze", "Silver", "Gold"]
const _CAN: PackedStringArray = ["Small", "Medium", "Large", "Huge"]
const _LETTERS := "RGOVBPYCS"
const _BEAN: Array[Color] = [
	Color(1, 0, 0), Color(0, 1, 0), Color(1, 0.647, 0), Color(0.58, 0, 0.827),
	Color(0, 0, 1), Color(1, 0.753, 0.796), Color(1, 1, 0), Color(0, 1, 1), Color(0.753, 0.753, 0.753),
]
const _BROWN := Color(0.2, 0.1, 0.0)
const _SELECTED := Color(1.0, 0.98, 0.15)
const _ROLLOVER := Color(0.15, 0.82, 1.0)
const _PRESSED := Color(0.8, 0.8, 0.0)
const _BAR_TEXT := Color(0.05, 0.14, 0.2)
const _VISIBLE := 10
const _BOXES := 8

var _mode := 0
var _species := 0
var _variety := 0
var _picked := 0
var _basket_from := 0
var _page := Vector2.ZERO
var _title: Label
var _tabs: Array[TextureButton] = []
var _tab_names: Array[Label] = []
var _basket: Control
var _album: Control
var _trophies: Control
var _specials: Control
var _cups: Array[Control] = []
var _plates: Array[Label] = []
var _rows: Array[Button] = []
var _basket_art: TextureRect
var _basket_info: Label
var _detail_name: Label
var _detail_value: Label
var _shovel_bar: Control
var _can_bar: Control
var _basket_up: TextureButton
var _basket_down: TextureButton
var _album_art: TextureRect
var _species_name: Label
var _varieties: Array[Button] = []
var _beans: Array[ColorRect] = []
var _collected: Label
var _album_up: TextureButton
var _album_down: TextureButton
var _special := 0
var _answer := ""
var _special_rows: Array[Button] = []
var _special_photo: Control
var _special_info: Label
var _special_use: TextureButton
var _special_use_name: Label


func _ready() -> void:
	name = "Gardening"
	mouse_filter = MOUSE_FILTER_IGNORE
	_title = Label.new()
	_title.name = "Title"
	_title.text = _TITLES[0]
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_title)
	for index in _TAB_TEXT.size():
		var tab := TextureButton.new()
		tab.texture_normal = _TAB
		tab.ignore_texture_size = true
		tab.stretch_mode = TextureButton.STRETCH_SCALE
		tab.focus_mode = FOCUS_NONE
		tab.pressed.connect(_set_mode.bind(index))
		tab.mouse_entered.connect(_tint_tab.bind(index, true))
		tab.mouse_exited.connect(_tint_tab.bind(index, false))
		tab.button_down.connect(_press_tab.bind(index))
		add_child(tab)
		_tabs.append(tab)
		var caption := Label.new()
		caption.text = _TAB_TEXT[index]
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		caption.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(caption)
		_tab_names.append(caption)
	_basket = _panel()
	_album = _panel()
	_trophies = _panel()
	_specials = _panel()
	_build_basket()
	_build_album()
	_build_trophies()
	_build_specials()
	_set_mode(0)


func layout(page_size: Vector2) -> void:
	_page = page_size
	var body_px := maxi(int(page_size.y * 0.034), 12)
	var tab_top := page_size.y * 0.1
	var tab_size := Vector2(page_size.x * 0.23, page_size.y * 0.075)
	for index in _tabs.size():
		var origin := Vector2(page_size.x * (0.02 + float(index) * 0.245), tab_top)
		_tabs[index].position = origin
		_tabs[index].size = tab_size
		_tab_names[index].position = origin
		_tab_names[index].size = tab_size
		ToonGui.style_label(_tab_names[index], _BROWN, body_px, Color(0, 0, 0, 0), 0)
	var body := Rect2(Vector2(0, tab_top + tab_size.y + page_size.y * 0.02), Vector2(page_size.x, page_size.y * 0.78))
	_place_basket(body, body_px)
	_place_album(body, body_px)
	_place_case(body)
	_place_specials(body, body_px)
	_paint()


func refresh() -> void:
	_paint()


func _panel() -> Control:
	var panel := Control.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(PRESET_FULL_RECT)
	add_child(panel)
	return panel


func _build_basket() -> void:
	for index in _VISIBLE:
		var row := _text_button()
		row.pressed.connect(_choose_flower.bind(index))
		_basket.add_child(row)
		_rows.append(row)
	_basket_art = TextureRect.new()
	_basket_art.texture = _BASKET
	_basket_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_basket_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_basket_art.mouse_filter = MOUSE_FILTER_IGNORE
	_basket.add_child(_basket_art)
	_basket_info = _caption()
	_basket.add_child(_basket_info)
	_detail_name = _caption()
	_detail_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_basket.add_child(_detail_name)
	_detail_value = _caption()
	_detail_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_basket.add_child(_detail_value)
	_shovel_bar = _meter(Color(0.6, 0.4, 0.2))
	_can_bar = _meter(Color(0.4, 0.6, 1.0))
	_basket.add_child(_shovel_bar)
	_basket.add_child(_can_bar)
	_basket_up = _scroll_button(false, _turn_basket.bind(-1))
	_basket_down = _scroll_button(true, _turn_basket.bind(1))
	_basket.add_child(_basket_up)
	_basket.add_child(_basket_down)


func _build_album() -> void:
	_album_art = TextureRect.new()
	_album_art.texture = _ALBUM
	_album_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_album_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_album_art.mouse_filter = MOUSE_FILTER_IGNORE
	_album.add_child(_album_art)
	_species_name = _caption()
	_album.add_child(_species_name)
	for index in _BOXES:
		var variety := _text_button()
		variety.pressed.connect(_choose_variety.bind(index))
		_album.add_child(variety)
		_varieties.append(variety)
		var bean := ColorRect.new()
		bean.mouse_filter = MOUSE_FILTER_IGNORE
		_album.add_child(bean)
		_beans.append(bean)
	_collected = _caption()
	_collected.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_album.add_child(_collected)
	_album_up = _scroll_button(false, _turn_species.bind(-1))
	_album_down = _scroll_button(true, _turn_species.bind(1))
	_album.add_child(_album_up)
	_album.add_child(_album_down)


func _build_trophies() -> void:
	var art := TextureRect.new()
	art.texture = _CASE
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = MOUSE_FILTER_IGNORE
	_trophies.add_child(art)
	for index in _GARDEN.TROPHY_NAME.size():
		var cup := Control.new()
		cup.mouse_filter = MOUSE_FILTER_IGNORE
		cup.draw.connect(_draw_cup.bind(cup, index))
		_trophies.add_child(cup)
		_cups.append(cup)
		var plate := _caption()
		plate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plate.autowrap_mode = TextServer.AUTOWRAP_OFF
		_trophies.add_child(plate)
		_plates.append(plate)


func _build_specials() -> void:
	for id: int in _GARDEN.SPECIALS:
		var row := _text_button()
		row.set_meta("special", id)
		row.pressed.connect(_choose_special.bind(id))
		_specials.add_child(row)
		_special_rows.append(row)
	_special_photo = Control.new()
	_special_photo.mouse_filter = MOUSE_FILTER_IGNORE
	_special_photo.draw.connect(_draw_special)
	_specials.add_child(_special_photo)
	_special_info = _caption()
	_special_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_special_info.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_special_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_specials.add_child(_special_info)
	_special_use = TextureButton.new()
	_special_use.texture_normal = _OK_UP
	_special_use.texture_pressed = _OK_DOWN
	_special_use.texture_hover = _OK_HOVER
	_special_use.ignore_texture_size = true
	_special_use.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	_special_use.focus_mode = FOCUS_NONE
	_special_use.pressed.connect(_use_special)
	_specials.add_child(_special_use)
	_special_use_name = _caption()
	_special_use_name.text = "Use Special"
	_special_use_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_specials.add_child(_special_use_name)


func _caption() -> Label:
	var label := Label.new()
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	return label


func _text_button() -> Button:
	var button := Button.new()
	button.focus_mode = FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("disabled", empty)
	button.add_theme_stylebox_override("focus", empty)
	button.add_theme_color_override("font_hover_color", _ROLLOVER)
	button.add_theme_color_override("font_pressed_color", Color(1, 1, 0))
	button.add_theme_color_override("font_disabled_color", Color(0.4, 0.8, 0.4))
	return button


func _meter(fill: Color) -> Control:
	var bar := Control.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	var frame := ColorRect.new()
	frame.name = "Frame"
	frame.color = Color(0.8, 0.8, 0.7)
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(PRESET_FULL_RECT)
	bar.add_child(frame)
	var ink := ColorRect.new()
	ink.name = "Fill"
	ink.color = fill
	ink.mouse_filter = MOUSE_FILTER_IGNORE
	bar.add_child(ink)
	var label := Label.new()
	label.name = "Text"
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = MOUSE_FILTER_IGNORE
	bar.add_child(label)
	return bar


func _scroll_button(down: bool, call: Callable) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = _SCROLL_DOWN if down else _SCROLL_UP
	button.texture_hover = _SCROLL_HOVER
	button.texture_pressed = _SCROLL_DOWN if down else _SCROLL_UP
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = FOCUS_NONE
	button.pressed.connect(call)
	return button


func _place_basket(body: Rect2, body_px: int) -> void:
	var row_h := body.size.y * 0.045
	var list_top := body.position.y + body.size.y * 0.02
	for index in _rows.size():
		var row := _rows[index]
		row.position = Vector2(body.position.x + body.size.x * 0.02, list_top + float(index) * row_h)
		row.size = Vector2(body.size.x * 0.34, row_h)
		_style_button(row, body_px)
	var arrow := Vector2(body.size.x * 0.045, body.size.x * 0.045)
	_basket_up.position = Vector2(body.position.x + body.size.x * 0.36, list_top)
	_basket_down.position = Vector2(_basket_up.position.x, list_top + row_h * float(_VISIBLE - 1))
	_basket_up.size = arrow
	_basket_down.size = arrow
	var basket_side := body.size.y * 0.34
	_basket_art.position = Vector2(body.position.x + body.size.x * 0.42, body.position.y + body.size.y * 0.08)
	_basket_art.size = Vector2(basket_side, basket_side)
	_basket_info.position = Vector2(body.position.x + body.size.x * 0.02, list_top + row_h * float(_VISIBLE) + body.size.y * 0.02)
	_basket_info.size = Vector2(body.size.x * 0.4, body.size.y * 0.12)
	ToonGui.style_label(_basket_info, _BROWN, body_px, Color(0, 0, 0, 0), 0)
	_detail_name.position = Vector2(body.position.x + body.size.x * 0.58, body.position.y + body.size.y * 0.16)
	_detail_name.size = Vector2(body.size.x * 0.38, body.size.y * 0.08)
	_detail_value.position = Vector2(_detail_name.position.x, _detail_name.position.y + body.size.y * 0.08)
	_detail_value.size = _detail_name.size
	ToonGui.style_label(_detail_name, _BROWN, body_px, Color(0, 0, 0, 0), 0)
	ToonGui.style_label(_detail_value, _BROWN, body_px, Color(0, 0, 0, 0), 0)
	var bar := Vector2(body.size.x * 0.58, body.size.y * 0.07)
	_shovel_bar.position = Vector2(body.position.x + body.size.x * 0.38, body.position.y + body.size.y * 0.72)
	_can_bar.position = Vector2(_shovel_bar.position.x, _shovel_bar.position.y + bar.y + body.size.y * 0.03)
	_shovel_bar.size = bar
	_can_bar.size = bar
	_style_meter(_shovel_bar, body_px)
	_style_meter(_can_bar, body_px)


func _place_album(body: Rect2, body_px: int) -> void:
	var side := minf(body.size.x * 0.92, body.size.y * 0.82)
	_album_art.position = Vector2(body.position.x + (body.size.x - side) * 0.5, body.position.y)
	_album_art.size = Vector2(side, side)
	var art := _album_art
	_species_name.position = Vector2(art.position.x + art.size.x * 0.08, art.position.y + art.size.y * 0.66)
	_species_name.size = Vector2(art.size.x * 0.4, art.size.y * 0.08)
	ToonGui.style_label(_species_name, _BROWN, body_px, Color(0, 0, 0, 0), 0)
	var row_h := art.size.y * 0.055
	var list_top := art.position.y + art.size.y * 0.18
	for index in _varieties.size():
		var variety := _varieties[index]
		variety.position = Vector2(art.position.x + art.size.x * 0.5, list_top + float(index) * row_h)
		variety.size = Vector2(art.size.x * 0.42, row_h)
		_style_button(variety, maxi(body_px - 2, 11))
		var bean := _beans[index]
		bean.position = Vector2(art.position.x + art.size.x * 0.08 + float(index) * art.size.x * 0.045, art.position.y + art.size.y * 0.8)
		bean.size = Vector2(art.size.x * 0.04, art.size.y * 0.045)
	_collected.position = Vector2(body.position.x, art.position.y + art.size.y + body.size.y * 0.01)
	_collected.size = Vector2(body.size.x, body.size.y * 0.08)
	ToonGui.style_label(_collected, _BROWN, body_px, Color(0, 0, 0, 0), 0)
	var arrow := Vector2(body.size.x * 0.06, body.size.x * 0.06)
	_album_up.position = Vector2(art.position.x + art.size.x * 0.5 - arrow.x * 0.5, art.position.y + art.size.y * 0.02)
	_album_down.position = Vector2(_album_up.position.x, art.position.y + art.size.y * 0.84)
	_album_up.size = arrow
	_album_down.size = arrow


func _place_case(body: Rect2) -> void:
	var art := _trophies.get_child(0) as TextureRect
	var side := minf(body.size.x * 0.8, body.size.y * 0.92)
	art.position = Vector2(body.position.x + (body.size.x - side) * 0.5, body.position.y)
	art.size = Vector2(side, side)
	# Two shelves, two trophies on each. The numbers are where the painted
	# boards sit in the picture of the case.
	var px := maxi(int(side * 0.044), 10)
	for index in _cups.size():
		var middle := 0.32 if index % 2 == 0 else 0.68
		var shelf := 0.505 if index < 2 else 0.79
		var tall := 0.215 if index < 2 else 0.165
		var wide := tall * 0.9
		_cups[index].position = art.position + Vector2(middle - wide * 0.5, shelf - tall) * side
		_cups[index].size = Vector2(wide, tall) * side
		_cups[index].queue_redraw()
		_plates[index].position = art.position + Vector2(middle - 0.18, shelf + 0.012) * side
		_plates[index].size = Vector2(0.36, 0.085) * side
		ToonGui.style_label(_plates[index], Color(1.0, 0.95, 0.75), px, Color(0.2, 0.1, 0.0), maxi(int(px * 0.25), 2))


func _place_specials(body: Rect2, body_px: int) -> void:
	for row in _special_rows:
		row.size = Vector2(body.size.x * 0.44, body.size.y * 0.06)
		_style_button(row, body_px)
	var right := body.position.x + body.size.x * 0.5
	var wide := body.size.x * 0.46
	var side := minf(wide * 0.7, body.size.y * 0.4)
	_special_photo.position = Vector2(right + (wide - side) * 0.5, body.position.y + body.size.y * 0.03)
	_special_photo.size = Vector2(side, side)
	_special_photo.queue_redraw()
	_special_info.position = Vector2(right, _special_photo.position.y + side + body.size.y * 0.02)
	_special_info.size = Vector2(wide, body.size.y * 0.26)
	ToonGui.style_label(_special_info, _BROWN, body_px, Color(0, 0, 0, 0), 0)
	var button := body.size.y * 0.11
	_special_use.position = Vector2(right + (wide - button) * 0.5, body.position.y + body.size.y * 0.74)
	_special_use.size = Vector2(button, button)
	_special_use_name.position = Vector2(right, _special_use.position.y + button)
	_special_use_name.size = Vector2(wide, body.size.y * 0.06)
	ToonGui.style_label(_special_use_name, _BROWN, body_px, Color(0, 0, 0, 0), 0)


func _paint_specials() -> void:
	var owned: Array[int] = []
	for row in _special_rows:
		var id := int(row.get_meta("special"))
		var count: int = _GARDEN.special_count(id)
		row.visible = count > 0
		if count < 1:
			continue
		row.text = "%s x %d" % [String(_GARDEN.SPECIALS[id]["name"]), count]
		row.position = Vector2(_page.x * 0.02, _special_photo.position.y + float(owned.size()) * row.size.y)
		owned.append(id)
	if not owned.has(_special):
		_special = owned[0] if not owned.is_empty() else 0
	for row in _special_rows:
		row.add_theme_color_override("font_color", _BROWN if int(row.get_meta("special")) == _special else _BROWN.lightened(0.4))
	var showing := _special != 0
	_special_photo.visible = showing
	_special_use.visible = showing
	_special_use_name.visible = showing
	if not _answer.is_empty():
		_special_info.text = _answer
	elif showing:
		_special_info.text = String(_GARDEN.SPECIALS[_special]["about"])
	else:
		_special_info.text = "You have no gardening specials. Clarabelle sells Insta-Grow Fertilizer in her Cattlelog."
	_special_photo.queue_redraw()


func _choose_special(id: int) -> void:
	_special = id
	_answer = ""
	_paint_specials()


func _use_special() -> void:
	_answer = _GARDEN.use_special(_special)
	_paint_specials()


## A tied sack with a sprout on its label.
func _draw_special() -> void:
	var box := _special_photo.size
	if box.x < 2.0 or _special != _GARDEN.FERTILIZER:
		return
	var cloth := Color(0.80, 0.66, 0.42)
	var fold := Color(0.60, 0.46, 0.26)
	var leaf := Color(0.30, 0.65, 0.25)
	var at := func(x: float, y: float) -> Vector2: return Vector2(x, y) * box
	_special_photo.draw_rect(Rect2(Vector2.ZERO, box), Color(1.0, 1.0, 0.749))
	_special_photo.draw_colored_polygon(PackedVector2Array([
		at.call(0.40, 0.28), at.call(0.60, 0.28), at.call(0.76, 0.42), at.call(0.82, 0.66), at.call(0.77, 0.88),
		at.call(0.66, 0.93), at.call(0.34, 0.93), at.call(0.23, 0.88), at.call(0.18, 0.66), at.call(0.24, 0.42),
	]), cloth)
	_special_photo.draw_colored_polygon(PackedVector2Array([
		at.call(0.42, 0.27), at.call(0.33, 0.10), at.call(0.45, 0.14), at.call(0.52, 0.08), at.call(0.58, 0.14), at.call(0.68, 0.10), at.call(0.58, 0.27),
	]), cloth.lightened(0.15))
	_special_photo.draw_rect(Rect2(at.call(0.38, 0.245), Vector2(0.24, 0.05) * box), fold)
	_special_photo.draw_circle(at.call(0.5, 0.63), box.x * 0.19, Color(1.0, 0.98, 0.90), true, -1.0, true)
	_special_photo.draw_line(at.call(0.5, 0.75), at.call(0.5, 0.60), leaf.darkened(0.2), box.x * 0.025, true)
	_special_photo.draw_colored_polygon(PackedVector2Array([at.call(0.5, 0.63), at.call(0.42, 0.61), at.call(0.37, 0.52), at.call(0.46, 0.53)]), leaf)
	_special_photo.draw_colored_polygon(PackedVector2Array([at.call(0.5, 0.60), at.call(0.54, 0.51), at.call(0.63, 0.49), at.call(0.59, 0.58)]), leaf.lightened(0.15))


func _paint_trophies() -> void:
	var won: int = _GARDEN.trophies()
	for index in _cups.size():
		_plates[index].text = _GARDEN.TROPHY_NAME[index] if index < won else "Pick %d kinds" % ((index + 1) * _GARDEN.PER_TROPHY)
		_cups[index].queue_redraw()


## A cup with a flower on it. One that has not been won is only its shadow.
func _draw_cup(cup: Control, index: int) -> void:
	var size := cup.size
	if size.x < 2.0:
		return
	var won := index < int(_GARDEN.trophies())
	var metals: Array[Color] = [Color(0.80, 0.50, 0.25), Color(0.78, 0.80, 0.86), Color(1.0, 0.80, 0.22), Color(0.55, 0.88, 0.95)]
	var metal: Color = metals[index] if won else Color(0.25, 0.16, 0.08, 0.28)
	var dark := metal.darkened(0.3) if won else metal
	var at := func(x: float, y: float) -> Vector2: return Vector2(x, y) * size
	if won:
		cup.draw_arc(at.call(0.19, 0.27), size.x * 0.13, 0.0, TAU, 28, dark, size.x * 0.055, true)
		cup.draw_arc(at.call(0.81, 0.27), size.x * 0.13, 0.0, TAU, 28, dark, size.x * 0.055, true)
	var bowl := PackedVector2Array([at.call(0.2, 0.06), at.call(0.8, 0.06)])
	for step in 9:
		var turn := float(step) / 8.0
		bowl.append(at.call(0.5 + 0.28 * cos(turn * PI), 0.32 + 0.26 * sin(turn * PI)))
	cup.draw_colored_polygon(bowl, metal)
	cup.draw_colored_polygon(PackedVector2Array([at.call(0.45, 0.57), at.call(0.55, 0.57), at.call(0.6, 0.82), at.call(0.4, 0.82)]), dark)
	cup.draw_colored_polygon(PackedVector2Array([at.call(0.3, 0.82), at.call(0.7, 0.82), at.call(0.76, 1.0), at.call(0.24, 1.0)]), metal)
	if not won:
		return
	cup.draw_colored_polygon(PackedVector2Array([at.call(0.2, 0.06), at.call(0.8, 0.06), at.call(0.79, 0.12), at.call(0.21, 0.12)]), metal.lightened(0.45))
	var heart: Vector2 = at.call(0.5, 0.32)
	for petal in 6:
		var turn := TAU * float(petal) / 6.0
		cup.draw_circle(heart + Vector2(cos(turn), sin(turn)) * size.x * 0.09, size.x * 0.06, Color(1.0, 1.0, 1.0), true, -1.0, true)
	cup.draw_circle(heart, size.x * 0.06, Color(0.95, 0.35, 0.45), true, -1.0, true)


func _style_button(button: Button, px: int) -> void:
	button.add_theme_font_override("font", ToonGui.font())
	button.add_theme_font_size_override("font_size", maxi(px, 1))


func _style_meter(bar: Control, px: int) -> void:
	var label := bar.get_node("Text") as Label
	label.position = Vector2(bar.size.x * 0.03, 0)
	label.size = Vector2(bar.size.x * 0.94, bar.size.y)
	ToonGui.style_label(label, _BAR_TEXT, px, Color(0, 0, 0, 0), 0)


func _set_mode(mode: int) -> void:
	_mode = mode
	_answer = ""
	if _title != null:
		_title.text = _TITLES[mode]
	_basket.visible = mode == 0
	_album.visible = mode == 1
	_trophies.visible = mode == 2
	_specials.visible = mode == 3
	for index in _tabs.size():
		var chosen := index == mode
		_tabs[index].modulate = _SELECTED if chosen else Color.WHITE
		_tabs[index].mouse_filter = MOUSE_FILTER_IGNORE if chosen else MOUSE_FILTER_STOP
		_tabs[index].button_pressed = false
	_paint()


func _tint_tab(index: int, over: bool) -> void:
	if index == _mode:
		return
	_tabs[index].modulate = _ROLLOVER if over else Color.WHITE


func _press_tab(index: int) -> void:
	if index == _mode:
		return
	_tabs[index].modulate = _PRESSED


func _turn_basket(step: int) -> void:
	_basket_from = maxi(_basket_from + step, 0)
	_paint_basket()


func _turn_species(step: int) -> void:
	var rows: Array = _GARDEN.species_catalog()
	if rows.is_empty():
		return
	_species = clampi(_species + step, 0, rows.size() - 1)
	_variety = _first_variety()
	_paint_album()


func _choose_flower(row: int) -> void:
	_picked = _basket_from + row
	_paint_basket()


func _choose_variety(index: int) -> void:
	_variety = index
	_paint_album()


func _paint() -> void:
	if _rows.is_empty():
		return
	_paint_basket()
	_paint_album()
	_paint_trophies()
	_paint_specials()


func _paint_basket() -> void:
	var items: Array = _GARDEN.basket_items()
	var count := items.size()
	var last := maxi(count - _VISIBLE, 0)
	_basket_from = clampi(_basket_from, 0, last)
	if _picked >= count:
		_picked = 0
	for index in _rows.size():
		var slot := _basket_from + index
		var row := _rows[index]
		row.visible = slot < count
		if slot >= count or not (items[slot] is Dictionary):
			continue
		var flower: Dictionary = items[slot]
		row.text = _funny(int(flower.get("species", 49)), int(flower.get("variety", 0)))
		row.add_theme_color_override("font_color", Color(1, 1, 0) if slot == _picked else _BROWN)
	_end_scroll(_basket_up, _basket_from == 0)
	_end_scroll(_basket_down, _basket_from >= last)
	_basket_info.text = "Basket: %d / %d\nValue: %d jellybeans" % [count, _GARDEN.basket_max(), _GARDEN.basket_value()]
	var showing := count > 0 and _picked < count and items[_picked] is Dictionary
	_detail_name.visible = showing
	_detail_value.visible = showing
	if showing:
		var flower: Dictionary = items[_picked]
		var worth := int(flower.get("value", 0))
		_detail_name.text = _funny(int(flower.get("species", 49)), int(flower.get("variety", 0)))
		_detail_value.text = "Value: %d jellybean" % worth if worth == 1 else "Value: %d jellybeans" % worth
	_fill_meter(_shovel_bar, "%s Shovel: %d / %d" % [_SHOVEL[_GARDEN.shovel()], _GARDEN.shovel_skill(), _GARDEN.shovel_goal()], _GARDEN.shovel_skill(), _GARDEN.shovel_goal())
	_fill_meter(_can_bar, "%s Watering Can: %d / %d" % [_CAN[_GARDEN.can()], _GARDEN.can_skill(), _GARDEN.can_goal()], _GARDEN.can_skill(), _GARDEN.can_goal())


func _paint_album() -> void:
	var rows: Array = _GARDEN.species_catalog()
	if rows.is_empty():
		return
	_species = clampi(_species, 0, rows.size() - 1)
	var row: Dictionary = rows[_species]
	var species := int(row.get("id", 49))
	var varieties: Array = row.get("varieties", [])
	var owned := _owned(species)
	if _variety >= varieties.size():
		_variety = _first_variety()
	_species_name.text = String(row.get("name", "????")) if owned else "????"
	var has_this := false
	for index in _varieties.size():
		var button := _varieties[index]
		var bean := _beans[index]
		button.visible = index < varieties.size()
		bean.visible = false
		if index >= varieties.size():
			continue
		var known := _has(species, index)
		button.disabled = not known
		button.text = _funny(species, index) if known else "????"
		button.add_theme_color_override("font_color", _BROWN)
		if index == _variety and known:
			has_this = true
			_species_name.text = _funny(species, index)
	if has_this and _variety < varieties.size() and varieties[_variety] is Dictionary:
		var recipe := String((varieties[_variety] as Dictionary).get("beans", ""))
		for index in _beans.size():
			var bean := _beans[index]
			bean.visible = index < _BOXES
			if index < recipe.length():
				var letter := recipe.unicode_at(index)
				var color_index := _LETTERS.find(char(letter))
				bean.color = _BEAN[color_index] if color_index >= 0 else Color(0.5, 0.5, 0.5)
			else:
				bean.color = Color(0.5, 0.5, 0.5, 0.45)
	_collected.text = "Flower Varieties Collected: %d of %d" % [_GARDEN.collected(), _GARDEN.variety_total()]
	_end_scroll(_album_up, _species == 0)
	_end_scroll(_album_down, _species >= rows.size() - 1)


func _fill_meter(bar: Control, text: String, skill: int, goal: int) -> void:
	var label := bar.get_node("Text") as Label
	label.text = text
	var ink := bar.get_node("Fill") as ColorRect
	var inset := 3.0
	var span := maxf(bar.size.x - inset * 2.0, 0.0)
	var ratio := 0.0 if goal <= 0 else clampf(float(skill) / float(goal), 0.0, 1.0)
	ink.position = Vector2(inset, inset)
	ink.size = Vector2(span * ratio, maxf(bar.size.y - inset * 2.0, 0.0))


func _end_scroll(button: TextureButton, stuck: bool) -> void:
	button.modulate = Color(0.7, 0.7, 0.7, 0.5) if stuck else Color.WHITE
	button.mouse_filter = MOUSE_FILTER_IGNORE if stuck else MOUSE_FILTER_STOP


func _owned(species: int) -> bool:
	for key in _GARDEN.collected_keys():
		if key.begins_with("%d:" % species):
			return true
	return false


func _has(species: int, variety: int) -> bool:
	return _GARDEN.collected_keys().has("%d:%d" % [species, variety])


func _first_variety() -> int:
	var rows: Array = _GARDEN.species_catalog()
	if _species < 0 or _species >= rows.size():
		return 0
	var species := int((rows[_species] as Dictionary).get("id", 49))
	var varieties: Array = (rows[_species] as Dictionary).get("varieties", [])
	for index in varieties.size():
		if _has(species, index):
			return index
	return 0


func _funny(species: int, variety: int) -> String:
	return _GARDEN.flower_name(species, variety)
