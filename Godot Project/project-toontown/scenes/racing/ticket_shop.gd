extends Control

## KartShopGui. The clerk's card: pick a kart or an accessory, turn it around, and buy it.
## Buying a kart when you already have one asks you to return it first.

signal finished

const _SharpView := preload("res://scenes/gui/sharp_view.gd")
const _GARAGE := preload("res://scenes/racing/kart_garage.gd")
const _MODEL := preload("res://scenes/racing/kart_model.gd")
const _G := preload("res://scenes/gui/game_art.gd")
const _BRIGHT := preload("res://scenes/gui/bright_card.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _CLOCK := preload("res://scenes/gui/game_clock.gd")
const _TICKETS := preload("res://assets/gui/shticker/karts/tickets.png")
const _KART_ART := preload("res://assets/gui/kart_shop/Kart_MainMenuPanel_BuyKartIcon_4.png")
const _PART_ART := preload("res://assets/gui/kart_shop/Kart_MainMenuPanel_BuyAccessoryIcon_1.png")
const _ART := _G.ART
const _SECONDS := 180.0
const _CARD := Vector2(760.0, 620.0)
const _TRUNK := 16
const _KINDS: Dictionary[String, String] = {
	"hood": "Hood", "trunk": "Trunk", "front": "Front", "back": "Back", "rim": "Rims", "decal": "Decal", "color": "Paint",
}
const _TITLES: Dictionary[String, String] = {
	"main": "Kart Shop", "kart": "Buy a Kart", "return": "Return Your Kart?", "confirm_kart": "Buy This Kart?",
	"bought_kart": "Congratulations!", "accessory": "Buy Accessories", "confirm_acc": "Buy This Accessory?",
}

var _page := "main"
var _kind := "hood"
var _index := 0
var _rows: Array = []
var _pick: Dictionary = {}
var _left := _SECONDS
var _closed := false
var _yaw := deg_to_rad(-35.0)
var _spin := 0
var _shown := ""
var _view_on := false
## Why the clerk could not sell it.
var _trouble := ""
var _holder: _SharpView
var _view: SubViewport
var _world: Node3D
var _camera: Camera3D
var _kart: Node3D
var _clock: Control
var _karts: Tile
var _parts: Tile
var _yes: _FORM.Push
var _no: _FORM.Push
var _back: Arrow
var _next: Arrow
var _turn_left: _FORM.Push
var _turn_right: _FORM.Push
var _kind_buttons: Dictionary[String, _FORM.Push] = {}


## One of the two big choices on the first page.
class Tile extends _FORM.Press:
	var art: Texture2D

	func _draw() -> void:
		var face := _FORM.GREY if disabled else (tint.lightened(0.15) if lit() else tint)
		var area := Rect2(Vector2(2.0, 2.0), size - Vector2(4.0, 10.0))
		if sunk():
			area.position.y += 5.0
		else:
			_ART.shape(self, Rect2(area.position + Vector2(0.0, 6.0), area.size), 26.0, tint.darkened(0.4), tint.darkened(0.4))
		_ART.shape(self, area, size.y * 0.1, face.lightened(0.5), face, _ART.INK, 3.0)
		var page := Rect2(area.position + area.size * 0.07, Vector2(area.size.x * 0.86, area.size.y * 0.64))
		_ART.shape(self, page, size.y * 0.07, Color.WHITE, Color(0.93, 0.95, 1.0), face.darkened(0.3), 2.0)
		if art != null:
			var fit := minf(page.size.x * 0.86 / art.get_width(), page.size.y * 0.8 / art.get_height())
			var room := art.get_size() * fit
			draw_texture_rect(art, Rect2(page.get_center() - room * 0.5, room), false, Color(1.0, 1.0, 1.0, 0.4 if disabled else 1.0))
		_ART.write(self, caption, Vector2(area.get_center().x, area.position.y + area.size.y * 0.86), px, area.size.x * 0.88, Color.WHITE, face.darkened(0.65), int(px * 0.28))


## A round button with an arrow on it.
class Arrow extends _FORM.Press:
	var way := 1.0

	func _draw() -> void:
		var hub := size * 0.5
		var radius := size.x * 0.44
		var face := _FORM.GREY.lightened(0.25) if disabled else (tint.lightened(0.2) if lit() else tint)
		if sunk():
			hub.y += 2.0
		draw_circle(hub + Vector2(0.0, radius * 0.12), radius * 1.06, Color(0.0, 0.0, 0.0, 0.25), true, -1.0, true)
		draw_circle(hub, radius * 1.06, _ART.INK, true, -1.0, true)
		draw_circle(hub, radius * 0.95, face, true, -1.0, true)
		draw_circle(hub - Vector2(0.0, radius * 0.38), radius * 0.45, Color(1.0, 1.0, 1.0, 0.22), true, -1.0, true)
		draw_colored_polygon(PackedVector2Array([hub + Vector2(0.52 * way, 0.0) * radius, hub + Vector2(-0.32 * way, -0.5) * radius, hub + Vector2(-0.32 * way, 0.5) * radius]), Color(1.0, 1.0, 1.0, 0.5 if disabled else 1.0))


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build_view()
	_clock = _CLOCK.new()
	add_child(_clock)
	_karts = _tile("Buy a Kart", _G.LOOK.BLUE, _KART_ART, _open_karts)
	_parts = _tile("Buy Accessories", _G.LOOK.ORANGE, _PART_ART, _open_accessories)
	_yes = _push("Buy", _G.LOOK.GREEN)
	_yes.pressed.connect(_yes_pressed)
	_no = _push("Back", _G.LOOK.RED)
	_no.pressed.connect(_cancel)
	_back = _arrow(-1)
	_next = _arrow(1)
	_turn_left = _push("Turn Left", _G.LOOK.TEAL)
	_turn_right = _push("Turn Right", _G.LOOK.TEAL)
	for button: _FORM.Push in [_turn_left, _turn_right]:
		button.button_down.connect(_set_spin.bind(-1 if button == _turn_left else 1))
		button.button_up.connect(_set_spin.bind(0))
		button.mouse_exited.connect(_set_spin.bind(0))
	for kind: String in _KINDS:
		var button := _push(_KINDS[kind], _G.LOOK.YELLOW)
		button.pressed.connect(_choose_kind.bind(kind))
		_kind_buttons[kind] = button
	_show("main")


func _push(words: String, tint: Color) -> _FORM.Push:
	var button := _FORM.Push.new(words, tint)
	button.mouse_filter = MOUSE_FILTER_STOP
	add_child(button)
	return button


func _tile(words: String, tint: Color, art: Texture2D, what: Callable) -> Tile:
	var tile := Tile.new(words, tint)
	tile.art = art
	tile.mouse_filter = MOUSE_FILTER_STOP
	tile.pressed.connect(what)
	add_child(tile)
	return tile


func _arrow(way: int) -> Arrow:
	var arrow := Arrow.new("", _G.LOOK.BLUE)
	arrow.way = float(way)
	arrow.mouse_filter = MOUSE_FILTER_STOP
	arrow.pressed.connect(_step.bind(way))
	add_child(arrow)
	return arrow


func _process(delta: float) -> void:
	if _closed:
		return
	_left -= delta
	if _left <= 0.0:
		_close()
		return
	if _spin != 0 and _kart != null:
		_yaw += float(_spin) * deg_to_rad(72.0) * delta
		_kart.rotation.y = _yaw
	_layout()


func _close() -> void:
	if _closed:
		return
	_closed = true
	finished.emit()
	queue_free()


func _show(page: String) -> void:
	_page = page
	_spin = 0
	_trouble = ""
	_refresh()
	_layout()


func _refresh() -> void:
	_view_on = false
	var browsing := _page == "kart" or _page == "accessory"
	var main := _page == "main"
	_karts.visible = main
	_parts.visible = main
	_parts.disabled = not _GARAGE.has_kart()
	_back.visible = browsing
	_next.visible = browsing
	_back.disabled = _index <= 0
	_next.disabled = _index + 1 >= _rows.size()
	_turn_left.visible = browsing and not _rows.is_empty()
	_turn_right.visible = _turn_left.visible
	for kind: String in _kind_buttons:
		_kind_buttons[kind].visible = _page == "accessory"
		_kind_buttons[kind].mark(kind == _kind)
	_yes.visible = not main
	_yes.disabled = false
	_no.visible = _page != "bought_kart"
	_no.say("Exit" if main else ("Back" if browsing else "No"))
	_yes.say("OK" if _page == "bought_kart" else "Yes")
	match _page:
		"main":
			_hide_kart()
		"kart", "accessory":
			_yes.say("Buy" if _reason() == "" else _reason())
			_yes.disabled = _reason() != ""
			if _rows.is_empty():
				_hide_kart()
			elif _page == "kart":
				_show_kart(_bare(int(_rows[_index].get("id", 0))))
			else:
				_show_kart(_accessory_preview(_rows[_index]))
		"return":
			_show_kart(_bare(int(_GARAGE.dna()[0])))
		"confirm_kart", "bought_kart":
			_show_kart(_bare(int(_pick.get("id", 0))))
		"confirm_acc":
			_show_kart(_accessory_preview(_pick))


## Why the thing on show cannot be bought, or nothing when it can.
func _reason() -> String:
	if _rows.is_empty():
		return "Sold Out"
	if _page == "accessory" and _GARAGE.owned().size() >= _TRUNK:
		return "Your trunk is full."
	if _GARAGE.tickets() < maxi(int(_rows[_index].get("cost", 0)), 0):
		return "Not Enough Tickets!"
	return ""


func _yes_pressed() -> void:
	match _page:
		"kart":
			_buy_kart_pressed()
		"accessory":
			_buy_accessory_pressed()
		"return":
			_return_ok()
		"confirm_kart":
			_confirm_kart_ok()
		"bought_kart":
			_show("main")
		"confirm_acc":
			_confirm_acc_ok()


func _open_karts() -> void:
	_index = 0
	_fill_karts()
	_show("kart")


func _open_accessories() -> void:
	if not _GARAGE.has_kart():
		return
	_kind = "hood"
	_index = 0
	_fill_accessories()
	_show("accessory")


func _fill_karts() -> void:
	_rows = []
	var owned_body := -1
	if _GARAGE.has_kart():
		owned_body = int(_GARAGE.dna()[0])
	for entry in _MODEL.karts():
		if not (entry is Dictionary):
			continue
		var card: Dictionary = entry
		if int(card.get("id", -1)) == owned_body:
			continue
		_rows.append(card)
	if _index >= _rows.size():
		_index = 0


func _fill_accessories() -> void:
	_rows = []
	for entry in _MODEL.of_kind(_kind):
		if not (entry is Dictionary):
			continue
		var card: Dictionary = entry
		if int(card.get("cost", 0)) < 0:
			continue
		if _GARAGE.owns(int(card.get("id", -1))):
			continue
		_rows.append(card)
	if _index >= _rows.size():
		_index = 0


func _step(direction: int) -> void:
	if _rows.is_empty():
		return
	var next := _index + direction
	if next < 0 or next >= _rows.size():
		return
	_index = next
	_refresh()


func _choose_kind(kind: String) -> void:
	if _page != "accessory" or kind == _kind:
		return
	_kind = kind
	_index = 0
	_fill_accessories()
	_refresh()


func _buy_kart_pressed() -> void:
	if _page != "kart" or _rows.is_empty():
		return
	_pick = _rows[_index]
	if _GARAGE.tickets() < int(_pick.get("cost", 0)):
		return
	if _GARAGE.has_kart():
		_show("return")
	else:
		_show("confirm_kart")


func _return_ok() -> void:
	_show("confirm_kart")


func _confirm_kart_ok() -> void:
	var reason := _GARAGE.buy_kart(int(_pick.get("id", 0)), int(_pick.get("cost", 0)))
	if reason.is_empty():
		_show("bought_kart")
	else:
		_trouble = reason


func _buy_accessory_pressed() -> void:
	if _page != "accessory" or _rows.is_empty():
		return
	if _GARAGE.owned().size() >= 16:
		return
	_pick = _rows[_index]
	if _GARAGE.tickets() < maxi(int(_pick.get("cost", 0)), 0):
		return
	_show("confirm_acc")


func _confirm_acc_ok() -> void:
	var cost := maxi(int(_pick.get("cost", 0)), 0)
	var field := _MODEL.field_for(_kind)
	var reason := _GARAGE.buy_accessory(int(_pick.get("id", -1)), cost, field)
	if not reason.is_empty():
		_trouble = reason
		return
	_fill_accessories()
	_show("accessory")


func _cancel() -> void:
	match _page:
		"main":
			_close()
		"return", "confirm_kart":
			_show("kart")
		"confirm_acc":
			_show("accessory")
		_:
			_show("main")


func _bare(body: int) -> Array:
	return [body, -1, -1, -1, -1, -1, -1, -1, -1]


func _accessory_preview(card: Dictionary) -> Array:
	var row := _GARAGE.dna().duplicate()
	while row.size() < 9:
		row.append(-1)
	for field in range(3, 9):
		row[field] = -1
	row[_MODEL.field_for(_kind)] = int(card.get("id", -1))
	return row


func _hide_kart() -> void:
	_view_on = false
	_shown = ""


func _show_kart(row: Array) -> void:
	_view_on = true
	var key := str(row)
	if key == _shown:
		return
	_shown = key
	if _kart != null:
		_kart.free()
		_kart = null
	if row.is_empty() or int(row[0]) < 0:
		return
	_kart = _MODEL.build(row)
	_kart.rotation.y = _yaw
	_world.add_child(_kart)
	var body := int(row[0])
	var dist := 8.5 if body == 2 else 7.0
	_camera.look_at_from_position(Vector3(0, 2.2, dist), Vector3(0, 0.7, 0), Vector3.UP)


func _set_spin(direction: int) -> void:
	_spin = direction


func _build_view() -> void:
	_view = SubViewport.new()
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.size = Vector2i(512, 360)
	_holder = _SharpView.new()
	_holder.mouse_filter = MOUSE_FILTER_IGNORE
	_holder.visible = false
	_holder.add_child(_view)
	add_child(_holder)
	_world = Node3D.new()
	_view.add_child(_world)
	_camera = Camera3D.new()
	_camera.current = true
	# KartViewer stretches the kart to 1.5 times its height under a square 40
	# degree lens. In a 4:3 window that is this lens on a kart left alone.
	_camera.fov = 28.0
	_world.add_child(_camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	_world.add_child(sun)
	var fill := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.55)
	env.ambient_light_energy = 1.0
	env.ambient_light_sky_contribution = 0.0
	fill.environment = env
	_world.add_child(fill)


func _box(k: float) -> Rect2:
	return Rect2((get_viewport_rect().size - _CARD * k) * 0.5, _CARD * k)


func _window(k: float) -> Rect2:
	var top := 112.0 if _page == "accessory" else 72.0
	return Rect2(_box(k).position + Vector2(100.0, top) * k, Vector2(560.0, 410.0 - top) * k)


func _layout() -> void:
	if get_viewport_rect().size.y < 1.0:
		return
	var k := _G.step(self)
	var box := _box(k)
	var at := box.position
	var window := _window(k)
	_clock.call("put", at + Vector2(716.0, 26.0) * k, 44.0 * k)
	_clock.call("show_time", _left, _SECONDS)
	_holder.visible = _view_on
	_holder.position = window.position + Vector2.ONE * 4.0 * k
	_holder.size = window.size - Vector2.ONE * 8.0 * k
	_karts.put(Rect2(at + Vector2(40.0, 96.0) * k, Vector2(326.0, 360.0) * k), int(31.0 * k))
	_parts.put(Rect2(at + Vector2(394.0, 96.0) * k, Vector2(326.0, 360.0) * k), int(31.0 * k))
	_back.put(Rect2(Vector2(at.x + 28.0 * k, window.get_center().y - 31.0 * k), Vector2.ONE * 62.0 * k), 0)
	_next.put(Rect2(Vector2(at.x + 670.0 * k, window.get_center().y - 31.0 * k), Vector2.ONE * 62.0 * k), 0)
	_turn_left.put(Rect2(window.position.x + 12.0 * k, window.end.y - 40.0 * k, 104.0 * k, 30.0 * k), int(15.0 * k))
	_turn_right.put(Rect2(window.end.x - 116.0 * k, window.end.y - 40.0 * k, 104.0 * k, 30.0 * k), int(15.0 * k))
	var wide := 700.0 / _KINDS.size()
	for index: int in _KINDS.size():
		_kind_buttons[_KINDS.keys()[index]].put(Rect2(at + Vector2(30.0 + wide * index, 68.0) * k, Vector2(wide - 6.0, 36.0) * k), int(18.0 * k))
	_yes.put(Rect2(at + Vector2(270.0 if _page != "bought_kart" else 520.0, 546.0) * k, Vector2(290.0 if _page != "bought_kart" else 200.0, 52.0) * k), int(25.0 * k))
	_no.put(Rect2(at + Vector2(580.0, 546.0) * k, Vector2(150.0, 52.0) * k), int(24.0 * k))
	queue_redraw()


func _draw() -> void:
	var k := _G.step(self)
	var box := _box(k)
	_BRIGHT.frame(self, box, _TITLES[_page], _G.LOOK.BLUE, k)
	_draw_purse(Rect2(box.position + Vector2(30.0, 546.0) * k, Vector2(220.0, 52.0) * k), k)
	if _page == "main":
		_BRIGHT.wrap(self, "What would you like to buy?" if _GARAGE.has_kart() else "You need a kart before you can buy accessories for it!", Rect2(box.position + Vector2(40.0, 468.0) * k, Vector2(680.0, 64.0) * k), int(26.0 * k), _ART.INK)
		return
	var window := _window(k)
	_ART.shape(self, window, 18.0 * k, Color(0.75, 0.92, 1.0), Color(0.93, 0.98, 1.0), _G.LOOK.BLUE, 3.0 * k)
	draw_set_transform(Vector2(window.get_center().x, window.end.y - 62.0 * k), 0.0, Vector2(1.0, 0.24))
	draw_circle(Vector2.ZERO, window.size.x * 0.36, Color(0.3, 0.45, 0.65, 0.22), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	var middle := box.position.x + box.size.x * 0.5
	if _page != "kart" and _page != "accessory":
		_BRIGHT.wrap(self, _question(), Rect2(box.position + Vector2(60.0, 424.0) * k, Vector2(640.0, 108.0) * k), int(27.0 * k), _ART.INK)
		return
	if _rows.is_empty():
		_BRIGHT.wrap(self, "There is nothing left of this kind. You own it all!", window.grow(-60.0 * k), int(26.0 * k), _ART.INK)
		return
	var row: Dictionary = _rows[_index]
	_ART.fit(self, String(row.get("name", "Kart")), Vector2(middle, box.position.y + 440.0 * k), int(31.0 * k), 620.0 * k, _ART.INK)
	_ART.write(self, "%d of %d" % [_index + 1, _rows.size()], Vector2(middle, box.position.y + 470.0 * k), int(16.0 * k), 200.0 * k, Color(0.45, 0.4, 0.5))
	var cost := maxi(int(row.get("cost", 0)), 0)
	var afford := _GARAGE.tickets() >= cost
	var plate := Rect2(Vector2(middle - 120.0 * k, box.position.y + 486.0 * k), Vector2(240.0, 40.0) * k)
	var tint := _G.LOOK.GREEN if afford else _G.LOOK.RED
	_ART.shape(self, plate, 20.0 * k, tint.lightened(0.75), tint.lightened(0.6), tint, 2.5 * k)
	_ART.write(self, "Cost: %d Tickets" % cost, plate.get_center(), int(22.0 * k), 220.0 * k, _ART.INK)


## How many tickets are left to spend.
func _draw_purse(area: Rect2, k: float) -> void:
	_ART.shape(self, area, 16.0 * k, Color(0.2, 0.27, 0.62), Color(0.3, 0.39, 0.8), _ART.INK, 2.5 * k)
	var fit := 56.0 * k / maxf(_TICKETS.get_width(), _TICKETS.get_height())
	var room := _TICKETS.get_size() * fit
	draw_texture_rect(_TICKETS, Rect2(area.position + Vector2(38.0, 26.0) * k - room * 0.5, room), false)
	_ART.write(self, "%d Tickets" % _GARAGE.tickets(), area.position + Vector2(74.0, 26.0) * k, int(23.0 * k), 136.0 * k, Color(1.0, 0.93, 0.3), _ART.INK, int(6.0 * k), 0.0)


func _question() -> String:
	if _trouble != "":
		return _trouble
	match _page:
		"return":
			return "Are you sure you want to return your current Kart?"
		"confirm_kart":
			return "Buy the %s for %d Tickets?" % [String(_pick.get("name", "Kart")), int(_pick.get("cost", 0))]
		"confirm_acc":
			return "Buy the %s for %d Tickets?" % [String(_pick.get("name", "Accessory")), maxi(int(_pick.get("cost", 0)), 0)]
	return "The %s is all yours. Have fun at the races!" % String(_pick.get("name", "Kart"))
