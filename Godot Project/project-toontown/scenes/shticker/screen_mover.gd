extends CanvasLayer

## Move Screen Items, from the UI tab of the options page. Every piece of the screen gets
## a frame that can be dragged. Pieces that only show up now and then have a stand-in, on a
## page for each kind of thing. Where they were left is kept in ui_settings.gd.

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _HOMES := preload("res://scenes/shticker/screen_homes.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _PIECES: Dictionary = {
	"laff": ["LaffMeter", "Laff Meter", "_dock"],
	"chat": ["SpeedChat", "Chat Box", "_layout_buttons"],
	"friends": ["FriendsList", "Friends", "_layout"],
	"unites": ["UniteButton", "Unites", "_layout"],
	"book": ["ShtickerBook", "Shticker Book", "_place_button"],
	"boosts": ["BoostHud", "Boosts", "_place"],
	"tasks": ["TaskTracker", "Task Tracker", "_place"],
	"map": ["QuestMap", "Map Button", "_layout"],
	"achievements": ["ShtickerBook/AchievementPop", "Achievements", ""],
	"promotion": ["PromotionHud", "Promotion Card", ""],
	"metrics": ["PerformanceMetrics", "Speed Readout", ""],
	"position": ["PlayerPosition", "Position Readout", ""],
}
const _READOUTS: PackedStringArray = ["metrics", "position"]

var toon: Node
var hud: CanvasLayer

var _board: Control
var _buttons: Array[Button] = []
var _held := ""
var _grab := Vector2.ZERO
var _over := ""
## How far the card in the middle was dragged, so that it can be out of the way.
var _aside := Vector2.ZERO
var _card_held := false


## The pieces on the screen now, and the space each one takes up.
static func rects(screen: Node, owner_toon: Node) -> Dictionary:
	var found := {}
	for id: String in _PIECES:
		var holder: Node = owner_toon if id == "promotion" else screen
		if id in _READOUTS:
			# These belong to the whole game and place themselves.
			holder = screen.get_node_or_null("/root/DevConsole") if screen != null and screen.is_inside_tree() else null
		var piece := holder.get_node_or_null(String(_PIECES[id][0])) if holder != null else null
		if piece == null or not piece.has_method("screen_rect"):
			continue
		var area: Rect2 = piece.call("screen_rect")
		if area.size.x > 1.0:
			found[id] = area
	return found


static func open(owner_toon: Node, screen: CanvasLayer) -> void:
	if screen.get_parent().get_node_or_null("ScreenMover") != null:
		return
	var mover := (load("res://scenes/shticker/screen_mover.gd") as GDScript).new() as CanvasLayer
	mover.name = "ScreenMover"
	mover.set("toon", owner_toon)
	mover.set("hud", screen)
	screen.get_parent().add_child(mover)


func _ready() -> void:
	layer = 90
	_UI.moving = true
	_UI.moving_page = 0
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.gui_input.connect(_on_input)
	_board.draw.connect(_draw_board)
	add_child(_board)
	for index: int in 4:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.flat = true
		button.pressed.connect([_finish, _reset, _turn.bind(-1), _turn.bind(1)][index])
		button.mouse_entered.connect(_board.queue_redraw)
		button.mouse_exited.connect(_board.queue_redraw)
		_board.add_child(button)
		_buttons.append(button)


func _exit_tree() -> void:
	_UI.moving = false


func _process(_delta: float) -> void:
	var view := _board.get_viewport_rect().size
	var k := view.y / 720.0
	var box := _box(view, k)
	for index: int in 4:
		var side := index % 2
		var spot := Vector2(60.0 + side * 170.0, 148.0) if index < 2 else Vector2(20.0 + side * 360.0, 50.0)
		_buttons[index].size = (Vector2(150.0, 44.0) if index < 2 else Vector2(40.0, 40.0)) * k
		_buttons[index].position = box.position + spot * k
	_board.queue_redraw()


func _box(view: Vector2, k: float) -> Rect2:
	var area := Vector2(440.0, 206.0) * k
	return Rect2((view * 0.5 - area * 0.5 + _aside).clamp(Vector2.ZERO, (view - area).max(Vector2.ZERO)), area)


func _turn(by: int) -> void:
	_held = ""
	_over = ""
	_UI.moving_page = posmod(_UI.moving_page + by, _HOMES.PAGES.size())


## What can be dragged on the open page: the pieces that are on the screen, and stand-ins for the rest.
func _areas() -> Dictionary:
	var view := _board.get_viewport_rect().size
	var found := {}
	var live := rects(hud, toon)
	for id: String in live:
		if (id == "achievements") == (_UI.moving_page == 1) and _UI.moving_page < 2:
			found[id] = live[id]
	var homes := _HOMES.of(_UI.moving_page, view)
	for id: String in homes:
		if not found.has(id):
			var usual: Rect2 = homes[id]
			found[id] = Rect2(_UI.moved(id, usual.position, usual.size, view), usual.size)
	return found


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


func _on_input(event: InputEvent) -> void:
	var areas := _areas()
	var view := _board.get_viewport_rect().size
	var card := _box(view, view.y / 720.0)
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var click := event as InputEventMouseButton
		if not click.pressed:
			if _held != "":
				_UI.save_spots()
			_held = ""
			_card_held = false
			return
		if card.has_point(click.position):
			_card_held = true
			_grab = click.position - card.position
			return
		_held = _at(areas, click.position)
		if _held != "":
			_grab = click.position - (areas[_held] as Rect2).position
	elif event is InputEventMouseMotion:
		var here := (event as InputEventMouseMotion).position
		if _card_held:
			_aside = here - _grab - (view - card.size) * 0.5
		elif _held == "":
			_over = "" if card.has_point(here) else _at(areas, here)
		elif areas.has(_held):
			_drag(_held, areas[_held], here - _grab)


func _drag(id: String, area: Rect2, to: Vector2) -> void:
	var view := _board.get_viewport_rect().size
	var kept := to.clamp(Vector2.ZERO, (view - area.size).max(Vector2.ZERO))
	_UI.push_spot(id, (kept - area.position) / view)
	_settle(id)


func _settle(id: String) -> void:
	# The other pieces look for their new place themselves.
	if not _PIECES.has(id):
		return
	var piece := hud.get_node_or_null(String(_PIECES[id][0]))
	if id == "laff" and piece != null:
		piece.call("dock", _board.get_viewport_rect().size)
	elif String(_PIECES[id][2]) != "" and piece != null:
		piece.call(String(_PIECES[id][2]))


func _at(areas: Dictionary, spot: Vector2) -> String:
	var best := ""
	var least := INF
	for id: String in areas:
		var area: Rect2 = areas[id]
		if area.grow(6.0).has_point(spot) and area.get_area() < least:
			least = area.get_area()
			best = id
	return best


func _finish() -> void:
	_UI.save_spots()
	queue_free()


func _reset() -> void:
	var ids: Array = _HOMES.of(_UI.moving_page, _board.get_viewport_rect().size).keys()
	if _UI.moving_page == 0:
		ids.append_array(_PIECES.keys().filter(func(id: String) -> bool: return id != "achievements"))
	elif _UI.moving_page == 1:
		ids.append("achievements")
	_UI.clear_spots(ids)
	for id: String in ids:
		_settle(id)


func _draw_board() -> void:
	var view := _board.size
	var k := view.y / 720.0
	var apart := _UI.moving_page > 0
	# What is on the screen now is not what these pages move, so it fades back.
	_board.draw_rect(Rect2(Vector2.ZERO, view), Color(0.05, 0.1, 0.35, 0.72 if apart else 0.28))
	var areas := _areas()
	var tags: Array[Rect2] = []
	for id: String in areas:
		var area := (areas[id] as Rect2).grow(5.0 * k)
		var lit := id == _held or (id == _over and _held == "")
		var tint := _ART.GOLD if lit else Color(0.4, 0.8, 1.0)
		_board.draw_rect(area, Color(tint, 0.4 if apart else 0.22))
		var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
		for side: int in 4:
			_board.draw_dashed_line(corners[side], corners[(side + 1) % 4], Color.WHITE if not lit else tint, 3.5 * k, 11.0 * k)
		var title := String(_PIECES[id][1]) if _PIECES.has(id) else String(_HOMES.TITLES[id])
		var px := int(17.0 * k)
		var wide := ToonGui.font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 22.0 * k
		var top := area.position.y - 30.0 * k
		if top < 4.0:
			top = area.end.y + 5.0 * k
		if apart and id != "achievements" and area.size.y > 36.0 * k:
			top = area.get_center().y - 13.0 * k
		elif id == "achievements":
			top = area.end.y + 3.0 * k
		var tag := Rect2(Vector2(clampf(area.get_center().x - wide * 0.5, 4.0, view.x - wide - 4.0), top), Vector2(wide, 26.0 * k))
		# Pieces that sit over each other still need names that can be read.
		for other: Rect2 in tags:
			if other.intersects(tag):
				tag.position.y = other.end.y + 2.0 * k
		tags.append(tag)
		_ART.blob(_board, tag, 13.0 * k, tint.lightened(0.4), tint)
		_ART.write(_board, title, tag.get_center(), px, wide, _ART.INK, Color.WHITE, int(3.0 * k))
	var box := _box(view, k)
	_ART.card(_board, box, 26.0 * k, Color(0.3, 0.55, 0.95), 6.0 * k)
	_ART.write(_board, "Move Screen Items", Vector2(box.get_center().x, box.position.y + 30.0 * k), int(28.0 * k), 400.0 * k, Color(1.0, 0.85, 0.2), _ART.INK, int(8.0 * k))
	_ART.write(_board, _HOMES.PAGES[_UI.moving_page], Vector2(box.get_center().x, box.position.y + 62.0 * k), int(22.0 * k), 300.0 * k, _ART.INK)
	_ART.write(_board, "Page %d of %d" % [_UI.moving_page + 1, _HOMES.PAGES.size()], Vector2(box.get_center().x, box.position.y + 83.0 * k), int(14.0 * k), 300.0 * k, _ART.INK)
	_ART.write(_board, "Drag things wherever you like them, and they will stay there.", Vector2(box.get_center().x, box.position.y + 110.0 * k), int(16.0 * k), 410.0 * k, _ART.INK)
	_ART.write(_board, "This card can be dragged out of the way too.", Vector2(box.get_center().x, box.position.y + 130.0 * k), int(14.0 * k), 410.0 * k, _ART.INK)
	for index: int in 4:
		var button := _buttons[index]
		var pill := Rect2(button.position, button.size)
		var shade: Color = [Color(0.3, 0.78, 0.3), Color(1.0, 0.6, 0.2), Color(0.3, 0.6, 1.0), Color(0.3, 0.6, 1.0)][index]
		if button.is_hovered():
			shade = shade.lightened(0.25)
			pill = pill.grow(2.0 * k)
		_ART.blob(_board, Rect2(pill.position + Vector2(2.0, 4.0) * k, pill.size), 22.0 * k, Color(0.0, 0.0, 0.0, 0.3), Color(0.0, 0.0, 0.0, 0.3))
		_ART.blob(_board, pill, 22.0 * k, shade.lightened(0.4), shade.darkened(0.1))
		_ART.write(_board, ["All Done!", "Put Them Back", "<", ">"][index], pill.get_center(), int(19.0 * k), pill.size.x - 16.0 * k, Color.WHITE, shade.darkened(0.55), int(5.0 * k))
