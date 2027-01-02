class_name QuestMap
extends Control

## QuestMap. On a street, the corner button opens that branch's card from
## phase_4/models/questmap. The arrow is the toon. A numbered pin is a
## ToonTask that sends you to a building on this street, or a finished task
## you turn in at Toon HQ. A department icon marks a cog building that is
## standing on this street. The gray card is SuitHoodInfo's four department
## percentages, Bossbot, Lawbot, Cashbot, Sellbot, plus the Protobots' share.

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _BLDG := preload("res://scenes/interiors/shop_door.gd")
const _STREET := preload("res://scenes/streets/street_buildings.gd")
const _TIP := preload("res://scenes/quests/building_tip.gd")
const _TITLES := preload("res://scenes/places/zone_title.gd")
const _CORP := preload("res://assets/gui/cogs/CorpIcon.png")
const _LEGAL := preload("res://assets/gui/cogs/LegalIcon.png")
const _MONEY := preload("res://assets/gui/cogs/MoneyIcon.png")
const _SALES := preload("res://assets/gui/cogs/SalesIcon.png")
const _PROTO := preload("res://assets/gui/cogs/ProtoIcon.png")

const _DIR := "res://assets/gui/questmap/"
const _INK := Color(0.2, 0.2, 0.2, 1.0)
const _NONE := Vector2(INF, INF)
## The name takes the top of the old percentage spot and the percentages move
## down by this much, so the name never covers a road.
const _NAME_TALL := 0.055

# QuestMapGlobals.CornerPosTable. Top-right X, Y, then bottom-left X, Y, in Panda space.
# The Funny Farm streets, Driftwood Drive, Hickory Hollow and Sleep Street had no card. tools/street_maps draws theirs,
# and its SPAN table is where their rows come from.
const _CORNER := {
	1100: [596.439575, 146.409653, 28.039612, -421.990356],
	1200: [34.281967, -47.717041, -464.517944, -546.516968],
	1300: [713.403076, 361.576324, -83.596741, -435.423615],
	1400: [246.0, 232.0, -226.0, -240.0],
	2100: [161.735336, -59.985107, -512.664612, -734.385193],
	2200: [1.816254, 335.417358, -641.983643, -308.382629],
	2300: [870.224243, 536.165771, -89.175751, -423.234344],
	3100: [535.648132, 267.004578, 59.248276, -209.395325],
	3200: [429.647949, 561.224304, -31.951935, 99.624283],
	3300: [461.503418, 467.348511, -27.896454, -22.051422],
	4100: [-98.880981, 349.36908, -658.680908, -210.430862],
	4200: [283.292847, 658.077393, -289.50708, 85.277466],
	4300: [801.294067, 430.992218, -5.505768, -375.807678],
	5100: [760.089722, 526.236206, -139.510132, -373.3638],
	5200: [781.219727, 476.963623, -123.380096, -427.636261],
	5300: [203.715881, 429.168274, -390.284027, -164.83165],
	9100: [279.354584, 111.658554, -423.445221, -591.141357],
	9200: [420.817871, 204.719116, -220.182007, -436.280853],
	7100: [290.0, 118.0, -210.0, -382.0],
	7200: [216.0, 136.0, -424.0, -504.0],
	7300: [474.0, 95.0, -216.0, -595.0],
	9300: [348.0, 290.0, -292.0, -350.0],
	19100: [190.0, 190.0, -190.0, -190.0],
	19200: [180.0, 200.0, -220.0, -200.0],
	19300: [210.0, 187.0, -170.0, -193.0],
	20100: [482.0, 462.0, -118.0, -138.0],
	20200: [90.0, 450.0, -470.0, -110.0],
	20400: [1760.0, 1760.0, -1760.0, -1760.0],
}
## The street scenes were slid to the middle of the world when they were made,
## and the tables here still use the original spots. Adding this to a place in
## the scene gives its spot on the card, Panda X and Y. Silly Street and
## Punchline Place were never moved.
const _SLID := {
	1100: [243.21, -113.17],
	1200: [-208.25, -282.56],
	1300: [315.03, -36.86],
	2200: [12.0, 11.0],
	3100: [264.44, 28.64],
	3200: [234.24, 299.32],
	3300: [242.26, 245.81],
	4100: [-388.18, 36.37],
	4200: [-16.29, 345.24],
	4300: [451.22, 48.18],
	5100: [287.3, 105.5],
	5200: [331.83, 24.83],
	5300: [-50.97, 75.06],
	9100: [-100.99, -202.12],
	9200: [150.03, -72.42],
}
# QuestMapGlobals.HQPosTable and FishingSpotPosTable, Panda X and Y.
const _HQ := {
	1100: [365.0, 100.0],
	1200: [-25.0, -410.0],
	1300: [210.0, -200.0],
	1400: [-44.0, -80.0],
	2100: [-55.0, -350.0],
	2200: [-385.0, 70.0],
	2300: [490.0, 140.0],
	3100: [129.737, 51.9612],
	3200: [230.0, 200.0],
	3300: [268.052, 228.052],
	4100: [-330.0, -40.0],
	4200: [0.0, 555.0],
	4300: [326.0, 172.0],
	5100: [357.935, 28.45],
	5200: [345.0, 150.0],
	5300: [-138.597, 77.1236],
	9100: [-250.0, -160.0],
	9200: [322.91, -67.1147],
	7100: [-77.0, -138.0],
	7200: [-42.0, -95.0],
	7300: [10.0, -300.0],
	9300: [-144.0, 42.0],
	19100: [0.0, 32.0],
	19200: [0.0, 71.0],
	19300: [5.0, -94.0],
}
const _FISH := {
	1100: [368.148, -339.916],
	1200: [-394.913, -243.085],
	1300: [346.219, 88.2058],
	1400: [-105.0, -28.0],
	2100: [4.45088, -658.174],
	2200: [-223.506, 161.474],
	2300: [512.4, -69.9997],
	3100: [455.445, 15.6579],
	3200: [340.009, 462.856],
	3300: [54.17, 75.405],
	4100: [-570.662, -101.811],
	4200: [-205.722, 238.179],
	4300: [705.052, -26.4757],
	5100: [162.961, 57.4756],
	5200: [162.961, 113.59],
	5300: [120.848, -55.6079],
	9100: [106.796, -197.427],
	9200: [239.646, -330.58],
	7100: [83.0, -165.0],
	7200: [-54.0, -246.0],
	7300: [10.0, -199.0],
	9300: [224.0, 14.0],
	19100: [-58.0, -46.0],
	19200: [-150.0, 0.0],
	19300: [0.0, -12.0],
}
# QuestMapGlobals.CogInfoPosTable, the card's local X and Z.
const _COG_AT := {
	1100: [0.35, -0.2],
	1200: [0.3, -0.35],
	1300: [0.3, -0.25],
	1400: [0.335, -0.35],
	2100: [-0.3, -0.2],
	2200: [0.2, -0.2],
	2300: [0.35, -0.2],
	3100: [0.37, -0.2],
	3200: [0.35, -0.35],
	3300: [0.3, -0.2],
	4100: [0.45, -0.2],
	4200: [0.36, -0.3],
	4300: [0.4, -0.2],
	5100: [0.3, -0.2],
	5200: [0.3, -0.2],
	5300: [-0.3, -0.3],
	9100: [0.2, -0.2],
	9200: [-0.25, -0.2],
	7100: [0.335, -0.35],
	7200: [0.335, -0.35],
	7300: [0.335, -0.35],
	9300: [0.335, -0.35],
	19100: [0.335, -0.35],
	19200: [0.335, -0.35],
	19300: [0.335, -0.35],
	20100: [0.335, -0.35],
	20200: [0.335, -0.35],
	20400: [0.335, -0.35],
}
var _tasks: ToonTasks
var _zone := 0
var _span := PackedFloat32Array()
var _ready := false
var _open := false
var _where := Vector3.ZERO
var _heading := 0.0
var _time := 0.0

var _open_button: TextureButton
var _close_button: TextureButton
var _panel: Control
var _cog: ColorRect
## The street's name, on the same gray plate as the cog percentages.
var _name_plate: ColorRect
var _name_label: Label
var _arrow: TextureRect
var _icons: Array[TextureRect] = []
var _percents: Array[Label] = []
var _markers: Array[Control] = []
var _cog_marks: Array[Control] = []
var _cog_sig := ""
## What the mouse is on: the kind of cog building and how many floors it has.
var _tip: _TIP
var _cog_wait := 0.0


func setup(tasks: ToonTasks, zone: int) -> bool:
	_tasks = tasks
	_zone = zone
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 12
	var card := _texture("%s_%d_english.png" % [_dna(zone), zone])
	var closed := _texture("tt_t_gui_qst_mapClose.png")
	var opened := _texture("tt_t_gui_qst_mapOpen.png")
	var try_open := _texture("tt_t_gui_qst_mapTryToOpen.png")
	var try_close := _texture("tt_t_gui_qst_mapTryToClose.png")
	var arrow := _texture("tt_t_gui_qst_arrow.png")
	var pin := _texture("startPartyButton_inactive.png")
	# QuestMap.updateMap hides the map when this branch has no card. The
	# playground is one of those places: the original file has street cards only.
	if closed == null or opened == null or try_open == null or try_close == null or arrow == null or pin == null or card == null:
		visible = false
		return false
	_ready = true
	_panel = Control.new()
	_panel.name = "StreetMap"
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.visible = false
	add_child(_panel)
	var image := TextureRect.new()
	image.set_anchors_preset(Control.PRESET_FULL_RECT)
	image.offset_right = 0.0
	image.offset_bottom = 0.0
	image.texture = card
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(image)
	_cog = ColorRect.new()
	_cog.color = Color(1.0, 1.0, 1.0, 0.0)
	_cog.draw.connect(_draw_cog_card)
	_cog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_cog)
	_name_plate = ColorRect.new()
	_name_plate.color = _cog.color
	_name_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_name_plate)
	_name_label = Label.new()
	_name_label.text = String(_TITLES._PLACE.get(zone, ""))
	_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_plate.add_child(_name_label)
	# The city has every name on the picture, and no one row of Cogs for all of it.
	_cog.visible = not StreetSuits.LOOPS.has(zone)
	_name_plate.visible = _cog.visible and _name_label.text != ""
	var icons: Array[Texture2D] = [_CORP, _LEGAL, _MONEY, _SALES, _PROTO]
	var rates := _rates(zone)
	for index in icons.size():
		var icon := TextureRect.new()
		icon.texture = icons[index]
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_cog.add_child(icon)
		_icons.append(icon)
		var percent := Label.new()
		percent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		percent.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var rate := 0
		if index < rates.size():
			rate = rates[index]
		percent.text = "%d%%" % rate
		_cog.add_child(percent)
		_percents.append(percent)
	_cog.visible = rates.size() == icons.size()
	_arrow = TextureRect.new()
	_arrow.texture = arrow
	_arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_arrow)
	_tip = _TIP.new()
	_tip.name = "BuildingTip"
	_tip.z_index = 5
	_panel.add_child(_tip)
	_open_button = _button(closed, try_open, show_map)
	_close_button = _button(opened, try_close, hide_map)
	_close_button.visible = false
	if not get_viewport().size_changed.is_connected(_layout):
		get_viewport().size_changed.connect(_layout)
	_layout()
	set_meta("pin", pin)
	return true


func follow(where: Vector3, heading: float) -> void:
	_where = where
	_heading = heading
	if _open:
		_place_arrow()


## The corner map button stays off during a fight.
func set_corner_button(shown: bool) -> void:
	if not shown:
		hide_map()
		if _open_button != null:
			_open_button.visible = false
		return
	if _open_button != null and _ready and not _open:
		_open_button.visible = true


func toggle() -> void:
	if not _ready:
		return
	if _open:
		hide_map()
	else:
		show_map()


func show_map() -> void:
	if not _ready:
		return
	_open = true
	_time = 0.0
	_panel.visible = true
	_open_button.visible = false
	_close_button.visible = true
	_rebuild()
	_layout()


func hide_map() -> void:
	_open = false
	if _panel != null:
		_panel.visible = false
	if _close_button != null:
		_close_button.visible = false
	if _open_button != null and _ready:
		_open_button.visible = true


func _process(delta: float) -> void:
	if not _open:
		return
	_time += delta
	_place_arrow()
	_cog_wait -= delta
	if _cog_wait <= 0.0:
		_cog_wait = 0.4
		_refresh_cogs()
	_place_cogs()
	_point_at_cogs()
	var index := 0
	for marker in _markers:
		var rel: Vector2 = marker.get_meta("rel")
		var wave := (sin(_time * 16.0 + float(index) * PI / 3.0) + 1.0) * 0.005 + 0.04
		# image_scale 6 on a button about 0.147 units across, then the marker scale.
		_place_frac(marker, rel, wave * 0.882)
		_style_number(marker)
		_tint_marker(marker)
		index += 1


func _button(normal: Texture2D, hover: Texture2D, action: Callable) -> TextureButton:
	var button := TextureButton.new()
	button.texture_normal = normal
	button.texture_pressed = normal
	button.texture_hover = hover
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_SCALE
	button.focus_mode = Control.FOCUS_NONE
	button.z_index = 1
	button.pressed.connect(action)
	_GUI.button_sounds(button)
	add_child(button)
	return button


## The safe spot of the city, on the map of whoever has found it. It is a secret until then.
const _HIDEOUT := 20000
const _HIDEOUT_CITY := 20400
const _HIDEOUT_AT := Vector3(-1150.0, 0.0, 640.0)
var _secret: Label


func _mark_hideout() -> void:
	var known := _zone == _HIDEOUT_CITY and _tasks != null and _tasks.teleport.has(_HIDEOUT)
	if not known:
		if _secret != null:
			_secret.visible = false
		return
	if _secret == null:
		_secret = Label.new()
		_secret.text = "HIDEOUT"
		_secret.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_secret.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_secret.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# The same dark board the other names on this map have.
		var board := StyleBoxFlat.new()
		board.bg_color = Color(0.17, 0.18, 0.21)
		board.border_color = Color(1.0, 0.86, 0.3)
		board.set_border_width_all(2)
		board.set_corner_radius_all(6)
		_secret.add_theme_stylebox_override("normal", board)
		_panel.add_child(_secret)
		_panel.move_child(_secret, _arrow.get_index())
	_secret.visible = true
	_GUI.style_label(_secret, Color(1.0, 0.86, 0.3), maxi(int(_panel.size.y * 0.021), 9), _ART.INK, maxi(int(_panel.size.y * 0.007), 3))
	_secret.add_theme_font_override("font", _GUI.sign_font())
	_place_box(_secret, _scene_rel(_HIDEOUT_AT), 0.11, 0.036)


func _rebuild() -> void:
	for marker in _markers:
		marker.queue_free()
	_markers.clear()
	if _tasks == null:
		return
	var pin := get_meta("pin") as Texture2D
	var cards := _tasks.entries()
	for index in cards.size():
		var card: Dictionary = cards[index]
		var rel := _marker_rel(card)
		if is_inf(rel.x):
			continue
		var marker := Control.new()
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.set_meta("rel", rel)
		marker.set_meta("building", _marker_building(card))
		var icon := TextureRect.new()
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_right = 0.0
		icon.offset_bottom = 0.0
		icon.texture = pin
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.modulate = Color(1, 0, 0, 1)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.add_child(icon)
		var number := Label.new()
		number.set_anchors_preset(Control.PRESET_FULL_RECT)
		number.offset_right = 0.0
		number.offset_bottom = 0.0
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.text = str(index + 1)
		marker.add_child(number)
		_panel.add_child(marker)
		_markers.append(marker)


func _marker_rel(card: Dictionary) -> Vector2:
	# QuestMap.updateQuestInfo. A cog or trolley task has no street building
	# until it is finished. Then the pin sits on this street's Toon HQ.
	var the_ready := bool(card.get("ready", false))
	var kind := String(card.get("kind", ""))
	var turn_in := String(card.get("turn_in", ""))
	var place := ""
	if not the_ready:
		if kind == "fish":
			place = "fish"
		elif bool(card.get("on_the_way", false)) or kind == "visit" or kind == "deliver" or kind == "track":
			place = turn_in
		else:
			return _NONE
	else:
		place = turn_in
	if place == "hq":
		return _table_rel(_HQ)
	if place == "fish":
		return _table_rel(_FISH)
	if place.is_valid_int():
		return _building_rel(int(place))
	return _NONE


func _building_rel(interior_zone: int) -> Vector2:
	var building := _BLDG.find_for_zone(interior_zone)
	if building == null:
		building = _landmark(interior_zone)
	if building == null or not building.is_inside_tree():
		return _NONE
	var where := building.global_position
	var door := _BLDG.find_exterior_door(building)
	if door != null and door.is_inside_tree():
		where = door.global_position
	return _scene_rel(where)


func _table_rel(table: Dictionary) -> Vector2:
	var row := _floats(table, _zone)
	if row.size() < 2:
		return _NONE
	return _relative(row[0], row[1])


## Where something standing in the street scene goes on the card.
func _scene_rel(where: Vector3) -> Vector2:
	var slid := _floats(_SLID, _zone)
	if slid.size() < 2:
		return _relative(where.x, -where.z)
	return _relative(where.x + slid[0], -where.z + slid[1])


func _relative(panda_x: float, panda_y: float) -> Vector2:
	# QuestMap.transformAvPos. Panda X is Godot X. Panda Y is Godot -Z.
	var row := _span if _zone == 2000 and _span.size() >= 4 else _floats(_CORNER, _zone)
	if row.size() < 4:
		return Vector2.ZERO
	var span_x := row[0] - row[2]
	var span_y := row[1] - row[3]
	if absf(span_x) < 0.001 or absf(span_y) < 0.001:
		return Vector2.ZERO
	return Vector2((panda_x - row[2]) / span_x - 0.5, (panda_y - row[3]) / span_y - 0.5)


## The corner button, so the names at the edge of the screen keep off it.
func screen_rect() -> Rect2:
	if _open_button == null or not is_visible_in_tree():
		return Rect2()
	return _open_button.get_global_rect()


func _layout() -> void:
	if not _ready or _panel == null:
		return
	var view := get_viewport().get_visible_rect().size
	_GUI.place(_panel, view, 0.0, 0.0, 1.5, 1.5)
	# The rolled map sits just above the shticker book, right edges lined up.
	var book := ShtickerBook.closed_rect(view)
	var side := book.size.x * 0.205 / 0.305
	var at := Vector2(book.end.x - side, book.position.y - side - 6.0)
	if at.y < 0.0:
		at.y = book.end.y + 6.0
	at = preload("res://scenes/shticker/ui_settings.gd").moved("map", at, Vector2(side, side), view)
	_open_button.position = at
	_open_button.size = Vector2(side, side)
	_close_button.position = at
	_close_button.size = Vector2(side, side)
	var cog_at := _floats(_COG_AT, _zone)
	if cog_at.size() >= 2:
		_place_box(_cog, Vector2(cog_at[0], cog_at[1] - _NAME_TALL), 0.35, 0.105)
	_mark_hideout()
	_layout_name()
	_layout_cogs()
	_cog.queue_redraw()
	_place_arrow()
	_refresh_cogs()
	_place_cogs()
	var index := 0
	for marker in _markers:
		var rel: Vector2 = marker.get_meta("rel")
		var wave := (sin(_time * 16.0 + float(index) * PI / 3.0) + 1.0) * 0.005 + 0.04
		_place_frac(marker, rel, wave * 0.882)
		_style_number(marker)
		_tint_marker(marker)
		index += 1


## The street's shares in whole numbers that still add up to 100. Empty when it has none.
func _rates(zone: int) -> Array[int]:
	# Where every part has Cogs of its own, one row of numbers would be wrong everywhere.
	if StreetSuits.LOOPS.has(zone):
		return []
	var shares: Array = StreetSuits.SHARES.get(StreetSuits.ZONE_SLUG.get(zone, ""), [])
	var shown: Array[int] = []
	var total := 0
	for part: Variant in shares:
		shown.append(int(part))
		total += shown[-1]
	# Hand the rounded-off points to whoever lost the most.
	while not shown.is_empty() and total < 100:
		var best := 0
		for index in shown.size():
			if float(shares[index]) - shown[index] > float(shares[best]) - shown[best]:
				best = index
		shown[best] += 1
		total += 1
	return shown


func _layout_name() -> void:
	if _name_plate == null:
		return
	var tall := _panel.size.y * _NAME_TALL
	_name_plate.size = Vector2(_cog.size.x, tall)
	_name_plate.position = _cog.position - Vector2(0.0, tall)
	_name_label.position = Vector2.ZERO
	var px := maxi(int(tall * 0.72), 10)
	var wide := _GUI.font().get_string_size(_name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x
	var room := _name_plate.size.x - 6.0
	if wide > room:
		px = maxi(int(float(px) * room / wide), 8)
	_GUI.style_label(_name_label, Color.WHITE, px, _ART.INK, maxi(int(px * 0.3), 3))
	_name_label.size = _name_plate.size


## The street's name and its Cogs share one bright card, like the ToonTasks have.
func _draw_cog_card() -> void:
	var named := _name_plate.size.y if _name_plate.visible else 0.0
	var tall := _cog.size.y + named
	if tall < 12.0:
		return
	var tint := Color(0.15, 0.62, 0.98)
	var area := Rect2(0.0, -named, _cog.size.x, tall).grow(tall * 0.05)
	_ART.card(_cog, area, tall * 0.13, tint, tall * 0.03)
	if named > 0.0:
		_ART.blob(_cog, Rect2(0.0, -named, _cog.size.x, named), named * 0.4, tint.lightened(0.3), tint.darkened(0.12))


func _layout_cogs() -> void:
	if _percents.is_empty():
		return
	var span := _cog.size
	var step := span.x / _icons.size()
	var icon_px := minf(span.y * 0.5, step * 0.8)
	var font_px := maxi(int(span.y * 0.26), 8)
	# One even row: each Cog type's badge, with its number underneath.
	for index in _icons.size():
		var middle := step * (index + 0.5)
		var icon := _icons[index]
		icon.size = Vector2(icon_px, icon_px)
		icon.position = Vector2(middle - icon_px * 0.5, span.y * 0.09)
		var percent := _percents[index]
		_GUI.style_label(percent, _INK, font_px, Color(0, 0, 0, 0), 0)
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		percent.position = Vector2(middle - step * 0.5, span.y * 0.6)
		percent.size = Vector2(step, span.y * 0.36)


func _place_arrow() -> void:
	if _arrow == null:
		return
	_place_frac(_arrow, _scene_rel(_where), 0.05)
	# The arrow picture points right. Heading 0 faces Panda +Y, which is up
	# on the card. Positive heading turns left, so the picture turns counterclockwise.
	_arrow.rotation = deg_to_rad(-90.0 - _heading)


func _place_frac(node: Control, rel: Vector2, frac: float) -> void:
	var span := _panel.size
	var point := Vector2((rel.x + 0.5) * span.x, (0.5 - rel.y) * span.y)
	var box := span.x * frac
	node.size = Vector2(box, box)
	node.position = point - node.size * 0.5
	node.pivot_offset = node.size * 0.5


func _place_box(node: Control, rel: Vector2, wide: float, tall: float) -> void:
	var span := _panel.size
	var point := Vector2((rel.x + 0.5) * span.x, (0.5 - rel.y) * span.y)
	node.size = Vector2(span.x * wide, span.y * tall)
	node.position = point - node.size * 0.5


func _marker_building(card: Dictionary) -> Node:
	var the_ready := bool(card.get("ready", false))
	var kind := String(card.get("kind", ""))
	var turn_in := String(card.get("turn_in", ""))
	var place := turn_in if the_ready or bool(card.get("on_the_way", false)) or kind == "visit" or kind == "deliver" or kind == "track" else ""
	if not place.is_valid_int():
		return null
	var zone := int(place)
	var building := _BLDG.find_for_zone(zone)
	if building == null:
		building = _landmark(zone)
	return building


func _refresh_cogs() -> void:
	if _panel == null:
		return
	var spots: Array[Dictionary] = []
	var scene := get_tree().current_scene
	if scene != null:
		_gather_cogs(scene, spots)
	var sig := ""
	for spot in spots:
		sig += "%s:%s:%d;" % [String(spot["id"]), String(spot["track"]), int(spot["floors"])]
	if sig == _cog_sig:
		return
	_cog_sig = sig
	for marker in _cog_marks:
		if is_instance_valid(marker):
			marker.queue_free()
	_cog_marks.clear()
	var icons := {"c": _CORP, "l": _LEGAL, "m": _MONEY, "s": _SALES, "p": _PROTO}
	for spot in spots:
		var marker := TextureRect.new()
		var track := String(spot["track"])
		marker.texture = icons[track] if icons.has(track) else _mixed_icon(track)
		marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker.set_meta("rel", spot["rel"])
		marker.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# An emblem holds two or four medallions, so it needs more room to read.
		if track.begins_with("mix_"):
			marker.set_meta("frac", 0.085)
		marker.set_meta("letters", track.trim_prefix("mix_"))
		marker.set_meta("floors", int(spot["floors"]))
		_panel.add_child(marker)
		if _arrow != null:
			_panel.move_child(marker, _arrow.get_index())
		_cog_marks.append(marker)


func _gather_cogs(node: Node, spots: Array[Dictionary]) -> void:
	var label := str(node.name)
	if node is Node3D and label.begins_with("CogBuilding") and label.substr(11).is_valid_int() and node.has_meta("dept"):
		var tower := node as Node3D
		if tower.is_inside_tree():
			var where := tower.global_position
			spots.append({
				"id": label,
				"track": String(node.get_meta("dept")),
				"rel": _scene_rel(where),
				"floors": _floor_count(node),
			})
		return
	for child in node.get_children():
		_gather_cogs(child, spots)


func _place_cogs() -> void:
	for marker in _cog_marks:
		if not is_instance_valid(marker):
			continue
		_place_frac(marker, marker.get_meta("rel"), float(marker.get_meta("frac", 0.045)))


## The elevator knows how many floors its building has.
func _floor_count(tower: Node) -> int:
	var elevator: Variant = tower.get_meta("elevator") if tower.has_meta("elevator") else null
	if is_instance_valid(elevator) and elevator is Node:
		return int((elevator as Node).get_meta("floor_count", 0))
	return 0


## A building with more than one department shows the emblem from its front.
func _mixed_icon(track: String) -> Texture2D:
	var path := String(_STREET._MIXED_EMBLEMS.get(track.trim_prefix("mix_"), ""))
	if path == "" or not ResourceLoader.exists(path):
		return _SALES
	return load(path) as Texture2D


func _point_at_cogs() -> void:
	if _tip == null:
		return
	var mouse := _panel.get_local_mouse_position()
	var found: Control = null
	var nearest := INF
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		for marker in _cog_marks:
			if not is_instance_valid(marker):
				continue
			var far := mouse.distance_to(marker.position + marker.size * 0.5)
			# The icons are small, so the mouse only has to come close.
			if far < nearest and far <= maxf(marker.size.x * 0.75, 12.0):
				nearest = far
				found = marker
	if found == null:
		_tip.close()
		return
	_tip.open(String(found.get_meta("letters", "s")), int(found.get_meta("floors", 0)), maxf(_panel.size.y * 0.03, 14.0))
	_tip.position = found.position + Vector2((found.size.x - _tip.size.x) * 0.5, -_tip.size.y)


## A taken building keeps its pin, in grey, until the Toons take it back.
func _tint_marker(marker: Control) -> void:
	var icon := marker.get_child(0) as CanvasItem
	if icon == null:
		return
	var building: Variant = marker.get_meta("building") if marker.has_meta("building") else null
	var taken := is_instance_valid(building) and building is Node and (building as Node).has_meta("cog_building")
	icon.modulate = Color(0.55, 0.55, 0.55, 1) if taken else Color(1, 0, 0, 1)


func _style_number(marker: Control) -> void:
	var number := marker.get_child(1) as Label
	if number == null:
		return
	var px := maxi(int(marker.size.y * 0.42), 8)
	_GUI.style_label(number, Color(1, 1, 1, 1), px, Color(0, 0, 0, 0), 0)


func _texture(file_name: String) -> Texture2D:
	var path := _DIR + file_name
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _landmark(interior_zone: int) -> Node3D:
	var suffix := ""
	if interior_zone == 2513:
		suffix = "toon_landmark_TT_toonhall"
	elif interior_zone == 2518:
		suffix = "library_DNARoot"
	elif interior_zone == 2514:
		suffix = "bank_DNARoot"
	elif interior_zone == 2516:
		suffix = "school_house_DNARoot"
	elif interior_zone == 1508 or interior_zone == 2521 or interior_zone == 3509 or interior_zone == 4506 or interior_zone == 5503 or interior_zone == 9506:
		suffix = "clothes_shop_DNARoot"
	else:
		return null
	var scene := get_tree().current_scene
	if scene == null:
		return null
	return _find_suffix(scene, suffix)


func _find_suffix(node: Node, suffix: String) -> Node3D:
	if node is Node3D and str(node.name).ends_with(suffix):
		return node as Node3D
	for child in node.get_children():
		var found := _find_suffix(child, suffix)
		if found != null:
			return found
	return null


func _playground_span() -> PackedFloat32Array:
	var scene := get_tree().current_scene
	if scene == null:
		return PackedFloat32Array()
	var found := {"ok": false, "minx": 0.0, "maxx": 0.0, "miny": 0.0, "maxy": 0.0}
	_span_walk(scene, found)
	if not bool(found["ok"]):
		return PackedFloat32Array()
	var pad := 30.0
	return PackedFloat32Array([
		float(found["maxx"]) + pad,
		float(found["maxy"]) + pad,
		float(found["minx"]) - pad,
		float(found["miny"]) - pad,
	])


func _span_walk(node: Node, found: Dictionary) -> void:
	var label := str(node.name).to_lower()
	if "sky" in label or "cloud" in label:
		return
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		if mesh.mesh != null and mesh.is_inside_tree():
			var box := mesh.global_transform * mesh.get_aabb()
			if box.size.x < 2000.0 and box.size.y < 400.0 and box.size.z < 2000.0:
				var min_x := box.position.x
				var max_x := min_x + box.size.x
				var panda_min := -box.position.z - box.size.z
				var panda_max := -box.position.z
				if not bool(found["ok"]):
					found["ok"] = true
					found["minx"] = min_x
					found["maxx"] = max_x
					found["miny"] = panda_min
					found["maxy"] = panda_max
				else:
					found["minx"] = minf(float(found["minx"]), min_x)
					found["maxx"] = maxf(float(found["maxx"]), max_x)
					found["miny"] = minf(float(found["miny"]), panda_min)
					found["maxy"] = maxf(float(found["maxy"]), panda_max)
	for child in node.get_children():
		_span_walk(child, found)


func _dna(zone: int) -> String:
	var hood := zone - zone % 1000
	match hood:
		1000:
			return "donalds_dock"
		2000:
			return "toontown_central"
		3000:
			return "the_burrrgh"
		4000:
			return "minnies_melody_land"
		5000:
			return "daisys_garden"
		7000:
			return "funny_farm"
		9000:
			return "donalds_dreamland"
		19000:
			return "acorn_acres"
		20000:
			return "cog_nation"
		_:
			return ""


func _floats(table: Dictionary, zone: int) -> PackedFloat32Array:
	var found: Variant = table.get(zone, null)
	var packed := PackedFloat32Array()
	if found is Array:
		for item in found:
			packed.append(float(item))
	return packed
