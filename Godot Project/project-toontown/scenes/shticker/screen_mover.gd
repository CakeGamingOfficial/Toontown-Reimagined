extends CanvasLayer

## Move Screen Items, from the UI tab of the options page. Every piece of the screen gets
## a frame that can be dragged. Where they were left is kept in ui_settings.gd.

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _PIECES: Dictionary = {
	"laff": ["LaffMeter", "Laff Meter", "_dock"],
	"chat": ["SpeedChat", "Chat Box", "_layout_buttons"],
	"friends": ["FriendsList", "Friends", "_layout"],
	"unites": ["UniteButton", "Unites", "_layout"],
	"book": ["ShtickerBook", "Shticker Book", "_place_button"],
	"tasks": ["TaskTracker", "Task Tracker", "_place"],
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
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_STOP
	_board.gui_input.connect(_on_input)
	_board.draw.connect(_draw_board)
	add_child(_board)
	for index: int in 2:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.flat = true
		button.pressed.connect([_finish, _reset][index])
		button.mouse_entered.connect(_board.queue_redraw)
		button.mouse_exited.connect(_board.queue_redraw)
		_board.add_child(button)
		_buttons.append(button)


func _exit_tree() -> void:
	_UI.moving = false


func _process(_delta: float) -> void:
	var view := _board.get_viewport_rect().size
	var k := view.y / 720.0
	for index: int in 2:
		_buttons[index].size = Vector2(150.0, 44.0) * k
		_buttons[index].position = Vector2(view.x * 0.5 + (-160.0 if index == 0 else 10.0) * k, view.y * 0.5 + 34.0 * k)
	_board.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


func _on_input(event: InputEvent) -> void:
	var areas := rects(hud, toon)
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var click := event as InputEventMouseButton
		if not click.pressed:
			if _held != "":
				_UI.save_spots()
			_held = ""
			return
		_held = _at(areas, click.position)
		if _held != "":
			_grab = click.position - (areas[_held] as Rect2).position
	elif event is InputEventMouseMotion:
		var here := (event as InputEventMouseMotion).position
		if _held == "":
			_over = _at(areas, here)
		elif areas.has(_held):
			_drag(_held, areas[_held], here - _grab)


func _drag(id: String, area: Rect2, to: Vector2) -> void:
	var view := _board.get_viewport_rect().size
	var kept := to.clamp(Vector2.ZERO, (view - area.size).max(Vector2.ZERO))
	_UI.push_spot(id, (kept - area.position) / view)
	_settle(id)


func _settle(id: String) -> void:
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
	_UI.clear_spots()
	for id: String in _PIECES:
		_settle(id)


func _draw_board() -> void:
	var view := _board.size
	var k := view.y / 720.0
	_board.draw_rect(Rect2(Vector2.ZERO, view), Color(0.05, 0.1, 0.35, 0.28))
	var areas := rects(hud, toon)
	for id: String in areas:
		var area := (areas[id] as Rect2).grow(5.0 * k)
		var lit := id == _held or (id == _over and _held == "")
		var tint := _ART.GOLD if lit else Color(0.4, 0.8, 1.0)
		_board.draw_rect(area, Color(tint, 0.22))
		var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
		for side: int in 4:
			_board.draw_dashed_line(corners[side], corners[(side + 1) % 4], Color.WHITE if not lit else tint, 3.5 * k, 11.0 * k)
		var title := String(_PIECES[id][1])
		var px := int(17.0 * k)
		var wide := ToonGui.font().get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + 22.0 * k
		var top := area.position.y - 30.0 * k
		if top < 4.0:
			top = area.end.y + 5.0 * k
		var tag := Rect2(Vector2(clampf(area.get_center().x - wide * 0.5, 4.0, view.x - wide - 4.0), top), Vector2(wide, 26.0 * k))
		_ART.blob(_board, tag, 13.0 * k, tint.lightened(0.4), tint)
		_ART.write(_board, title, tag.get_center(), px, wide, _ART.INK, Color.WHITE, int(3.0 * k))
	var box := Rect2(view * 0.5 - Vector2(220.0, 90.0) * k, Vector2(440.0, 184.0) * k)
	_ART.card(_board, box, 26.0 * k, Color(0.3, 0.55, 0.95), 6.0 * k)
	_ART.write(_board, "Move Screen Items", Vector2(box.get_center().x, box.position.y + 32.0 * k), int(28.0 * k), 400.0 * k, Color(1.0, 0.85, 0.2), _ART.INK, int(8.0 * k))
	_ART.write(_board, "Drag things wherever you like them.", Vector2(box.get_center().x, box.position.y + 74.0 * k), int(19.0 * k), 400.0 * k, _ART.INK)
	_ART.write(_board, "They will stay there every time you play.", Vector2(box.get_center().x, box.position.y + 97.0 * k), int(16.0 * k), 400.0 * k, _ART.INK)
	for index: int in 2:
		var button := _buttons[index]
		var pill := Rect2(button.position, button.size)
		var shade: Color = [Color(0.3, 0.78, 0.3), Color(1.0, 0.6, 0.2)][index]
		if button.is_hovered():
			shade = shade.lightened(0.25)
			pill = pill.grow(2.0 * k)
		_ART.blob(_board, Rect2(pill.position + Vector2(2.0, 4.0) * k, pill.size), 22.0 * k, Color(0.0, 0.0, 0.0, 0.3), Color(0.0, 0.0, 0.0, 0.3))
		_ART.blob(_board, pill, 22.0 * k, shade.lightened(0.4), shade.darkened(0.1))
		_ART.write(_board, ["All Done!", "Put Them Back"][index], pill.get_center(), int(19.0 * k), pill.size.x - 16.0 * k, Color.WHITE, shade.darkened(0.55), int(5.0 * k))
