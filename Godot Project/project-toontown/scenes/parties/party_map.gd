extends Control

## The party grounds from above, on the planner's Design page. Pieces are dragged here from the
## list, dragged around, and dragged off to take them away. A right click also takes one away.

signal changed()
## Something could not be done, and why.
signal refused(why: String)

const _SHOP := preload("res://scenes/parties/party_shop.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _GRASS := Color(0.45, 0.78, 0.33)

var pieces: Array[Dictionary] = []
## Jellybeans this Toon could spend.
var purse := 0
## What is being dragged, and whether it was already on the map.
var _held: Dictionary = {}
var _new := false
var _at := Vector2.ZERO
var _over: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_exited.connect(func() -> void:
		_over = {}
		queue_redraw())


func cell() -> float:
	return size.x / _SHOP.COLS


## Picks up a new piece from the list. The mouse button is already down.
func carry(row: Dictionary) -> void:
	var why := _why_not(row)
	if why != "":
		refused.emit(why)
		return
	_held = row.duplicate()
	_new = true
	_at = get_local_mouse_position()
	queue_redraw()


func holding() -> bool:
	return not _held.is_empty()


## Puts a new piece in the first place it fits, for a click with no drag.
func add(row: Dictionary) -> void:
	var why := _why_not(row)
	if why != "":
		refused.emit(why)
		return
	# From the middle outward, so a few pieces make a party and not a corner.
	var spots: Array[Vector2i] = []
	for y: int in _SHOP.ROWS:
		for x: int in _SHOP.COLS:
			spots.append(Vector2i(x, y))
	spots.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - Vector2i(8, 7)).length() < Vector2(b - Vector2i(8, 7)).length())
	for spot: Vector2i in spots:
		if _SHOP.fits(pieces, row, spot.x, spot.y):
			_place(row.duplicate(), spot)
			return
	refused.emit("There is no room left for that. Move something first!")


func _why_not(row: Dictionary) -> String:
	if _SHOP.count(pieces, row) >= int(row["limit"]):
		return "You can only have %d of those." % int(row["limit"]) if int(row["limit"]) > 1 else "You already have one of those."
	if _SHOP.cost(pieces) + int(row["cost"]) > purse:
		return "You don't have enough jellybeans for that."
	return ""


func _place(piece: Dictionary, spot: Vector2i) -> void:
	piece["x"] = spot.x
	piece["y"] = spot.y
	if not pieces.any(func(other: Dictionary) -> bool: return is_same(other, piece)):
		pieces.append(piece)
	# Only one size of jukebox and dance floor.
	for pair: Array in _SHOP.PAIRS:
		if String(piece["kind"]) == "a" and pair.has(int(piece["id"])):
			for other: Dictionary in pieces.duplicate():
				if String(other["kind"]) == "a" and pair.has(int(other["id"])) and int(other["id"]) != int(piece["id"]):
					pieces.erase(other)
					refused.emit("The %s took the place of the other one." % String(piece["name"]).get_slice(",", 0))
	ToonGui.play_sfx(self, ToonGui.CLICK_SFX)
	changed.emit()
	queue_redraw()


func take_away(piece: Dictionary) -> void:
	if String(piece["kind"]) == "a" and int(piece["id"]) == _SHOP.CLOCK:
		refused.emit("Every party needs its Party Clock.")
		return
	for index: int in pieces.size():
		if is_same(pieces[index], piece):
			pieces.remove_at(index)
			break
	_over = {}
	changed.emit()
	queue_redraw()


func _under(at: Vector2) -> Dictionary:
	var spot := Vector2i((at / cell()).floor())
	for piece: Dictionary in pieces:
		if _SHOP.covers(piece["x"], piece["y"], piece["w"], piece["h"]).has(spot):
			return piece
	return {}


## The square a held piece would sit on, with the mouse at its middle.
func _spot(piece: Dictionary) -> Vector2i:
	var corner := (_at / cell() - Vector2(piece["w"], piece["h"]) * 0.5).round()
	return Vector2i(int(corner.x) + floori((int(piece["w"]) - 1) / 2.0), int(corner.y) + floori(int(piece["h"]) / 2.0))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _held.is_empty():
		var found := _under((event as InputEventMouseMotion).position)
		if not is_same(found, _over):
			_over = found
			tooltip_text = String(found.get("name", ""))
			queue_redraw()
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or not _held.is_empty():
		return
	var piece := _under(click.position)
	if piece.is_empty():
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		take_away(piece)
	elif click.button_index == MOUSE_BUTTON_LEFT:
		_held = piece
		_new = false
		_at = click.position
		queue_redraw()
	accept_event()


## The rest of a drag can be anywhere on the screen, so it is not left to _gui_input.
func _input(event: InputEvent) -> void:
	if _held.is_empty() or not is_visible_in_tree():
		return
	if event is InputEventMouseMotion:
		_at = get_local_mouse_position()
		queue_redraw()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT and not event.is_pressed():
		get_viewport().set_input_as_handled()
		_at = get_local_mouse_position()
		drop()


func drop() -> void:
	var piece := _held
	_held = {}
	var inside := Rect2(Vector2.ZERO, size).grow(cell()).has_point(_at)
	var spot := _spot(piece)
	if inside and _SHOP.fits(pieces, piece, spot.x, spot.y):
		_place(piece, spot)
	elif not inside and not _new:
		take_away(piece)
	elif inside:
		refused.emit("It doesn't fit there.")
	queue_redraw()


func _box(piece: Dictionary, spot: Vector2i) -> Rect2:
	return Rect2(Vector2(_SHOP.covers(spot.x, spot.y, piece["w"], piece["h"])[0]) * cell(), Vector2(piece["w"], piece["h"]) * cell())


func _draw() -> void:
	var c := cell()
	# The hedge around the grass, dark and then lighter.
	for hedge: Vector2 in [Vector2(0.34, 0.45), Vector2(0.16, 0.12)]:
		var leaf := _GRASS.darkened(hedge.y)
		for y: int in _SHOP.ROWS:
			for x: int in _SHOP.COLS:
				if _SHOP.open(Vector2i(x, y)):
					_ART.blob(self, Rect2(Vector2(x, y) * c, Vector2.ONE * c).grow(c * hedge.x), c * 0.45, leaf, leaf)
	for y: int in _SHOP.ROWS:
		for x: int in _SHOP.COLS:
			if _SHOP.open(Vector2i(x, y)):
				var square := Rect2(Vector2(x, y) * c, Vector2.ONE * c)
				draw_rect(square, _GRASS.lightened(0.06 if (x + y) % 2 == 0 else 0.24))
				draw_rect(square, Color(1.0, 1.0, 1.0, 0.45), false, maxf(c * 0.05, 1.0))
	for piece: Dictionary in pieces:
		if not is_same(piece, _held):
			_draw_piece(piece, _box(piece, Vector2i(piece["x"], piece["y"])), Color(1.0, 0.88, 0.3) if is_same(piece, _over) else Color(1.0, 1.0, 1.0, 0.85), 1.0)
	if _held.is_empty():
		return
	var spot := _spot(_held)
	if Rect2(Vector2.ZERO, size).grow(c).has_point(_at):
		var fine := _SHOP.fits(pieces, _held, spot.x, spot.y)
		var tint := Color(0.25, 0.85, 0.3) if fine else Color(0.95, 0.2, 0.15)
		draw_rect(_box(_held, spot), Color(tint, 0.55))
		draw_rect(_box(_held, spot), tint, false, maxf(c * 0.12, 1.5))
	var shape := Vector2(_held["w"], _held["h"]) * c
	_draw_piece(_held, Rect2(_at - shape * 0.5, shape), Color(1.0, 0.88, 0.3), 0.85)


## A piece is see-through, with every square it takes up tinted and lined, so its size is plain.
func _draw_piece(piece: Dictionary, box: Rect2, rim: Color, alpha: float) -> void:
	var c := cell()
	var tint := Color(0.2, 0.5, 1.0) if String(piece["kind"]) == "a" else Color(1.0, 0.42, 0.7)
	var pointed := rim.b < 0.5
	draw_rect(box, Color(tint, (0.55 if pointed else 0.38) * alpha))
	for across: int in range(1, int(piece["w"])):
		draw_line(box.position + Vector2(across * c, 0.0), box.position + Vector2(across * c, box.size.y), Color(1.0, 1.0, 1.0, 0.5 * alpha), maxf(c * 0.05, 1.0))
	for down: int in range(1, int(piece["h"])):
		draw_line(box.position + Vector2(0.0, down * c), box.position + Vector2(box.size.x, down * c), Color(1.0, 1.0, 1.0, 0.5 * alpha), maxf(c * 0.05, 1.0))
	var drawn := _SHOP.picture(piece["kind"], piece["id"])
	if drawn != null:
		var side := minf(box.size.x, box.size.y) * 0.96
		# Something one square big is hard to make out when it is faint.
		var faint := 0.8 if int(piece["w"]) == 1 else 0.55
		draw_texture_rect(drawn, Rect2(box.get_center() - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(1.0, 1.0, 1.0, alpha * (0.95 if pointed else faint)))
	draw_rect(box.grow(-c * 0.05), rim if pointed else tint.darkened(0.25), false, maxf(c * 0.1, 1.5))
