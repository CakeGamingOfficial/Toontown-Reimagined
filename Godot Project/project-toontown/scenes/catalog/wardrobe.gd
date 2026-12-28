extends "res://scenes/gui/bright_screen.gd"

## ClosetGUI. Shirts and bottoms from every catalog issue, for this toon's gender, with a
## picture of each. The Toon turns to face the player and wears whatever is clicked.

signal shut

const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _BOOTH := preload("res://scenes/interiors/house_pictures.gd")
const _ISSUE := "res://assets/catalog/issue.json"
## MakeAToon.hprDelta is one degree a frame. The Make a Toon screen turns at 1.6 rad/s.
const _SPIN := 1.6
const _CELL := Vector2(98.0, 98.0)
const _ACROSS := 3

var _style: ToonStyle
var _actor: ToonActor
var _tops: Array[Dictionary] = []
var _bottoms: Array[Dictionary] = []
var _top := 0
var _bottom := 0
var _kept := false
## A guest at somebody's estate may look, but nothing is kept.
var trying := false
var _shirts := true
var _tabs: Array[Button] = []
var _scroll: ScrollContainer
var _grid: GridContainer
var _cells: Array[Button] = []
var _booth: SubViewport
var _shuffle_button: Button
var _done_button: Button
var _cancel_button: Button
var _spinners: Array[Button] = []
var _snap := {}
var _spin := 0.0
var _heading := 0.0
var _first_heading := 0.0
var _hold_cam := false
var _frozen_cam: Camera3D
var _frozen_xform := Transform3D.IDENTITY
var _frozen_top := false


func _init() -> void:
	super()
	wide = 344.0
	tall = 692.0
	dim = 0.0


func open(actor: ToonActor, style: ToonStyle) -> bool:
	_actor = actor
	_style = style
	_snap = _snapshot(style)
	var clothes := _all_clothes(style.gender if style != null else "")
	_tops = clothes["tops"]
	_bottoms = clothes["bottoms"]
	_top = _place_current(_tops, _snap, "shirt")
	_bottom = _place_current(_bottoms, _snap, "bottom")
	_remember_camera()
	_hold_cam = true
	_first_heading = _read_heading()
	if _frozen_cam != null:
		var host := _turn_host()
		if host != null:
			_apply_heading(float(host.call("_heading_toward", _frozen_xform.origin - _actor.global_position)))
	_turn_page(true)
	await shut
	return _kept


func _build() -> void:
	# A late process puts the camera back after the follow camera runs.
	process_priority = 100
	_booth = _BOOTH.new()
	add_child(_booth)
	_tabs.append(BUTTON.make(card, "", "Shirts", LOOK.BLUE, _turn_page.bind(true)))
	_tabs.append(BUTTON.make(card, "", "Bottoms", LOOK.ORANGE, _turn_page.bind(false)))
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(_scroll)
	_grid = GridContainer.new()
	_grid.columns = _ACROSS
	_scroll.add_child(_grid)
	_shuffle_button = BUTTON.make(card, "", "Surprise Me!", LOOK.PURPLE, _shuffle)
	_done_button = BUTTON.make(card, "yes", "Done", LOOK.GREEN, _done)
	_cancel_button = BUTTON.make(card, "no", "Cancel", LOOK.RED, _cancel)
	for left: bool in [true, false]:
		var button := BUTTON.make(self, "", "<  Turn" if left else "Turn  >", LOOK.TEAL, func() -> void: _spin = 0.0)
		button.button_down.connect(func() -> void: _spin = _SPIN if left else -_SPIN)
		button.button_up.connect(func() -> void: _spin = 0.0)
		_spinners.append(button)


func _home(view: Vector2) -> Vector2:
	return Vector2(14.0 * k, (view.y - card.size.y) * 0.5)


func _seat() -> void:
	_tabs[0].call("seat", 22.0, 64.0, 146.0, 38.0, k)
	_tabs[1].call("seat", 176.0, 64.0, 146.0, 38.0, k)
	_scroll.position = Vector2(18.0, 110.0) * k
	_scroll.size = Vector2(wide - 28.0, tall - 220.0) * k
	_grid.add_theme_constant_override("h_separation", int(4.0 * k))
	_grid.add_theme_constant_override("v_separation", int(4.0 * k))
	for cell in _cells:
		cell.custom_minimum_size = _CELL * k
	_shuffle_button.call("seat", wide * 0.5 - 90.0, tall - 102.0, 180.0, 38.0, k)
	_done_button.call("seat", 26.0, tall - 56.0, 142.0, 42.0, k)
	_cancel_button.call("seat", 176.0, tall - 56.0, 142.0, 42.0, k)
	# Under the Toon's feet, in what is left of the window.
	var view := get_viewport().get_visible_rect().size / k
	var middle := view.x * 0.5
	if _actor != null and is_instance_valid(_actor) and _frozen_cam != null:
		middle = _frozen_cam.unproject_position(_actor.global_position).x / k
	middle = clampf(middle, wide + 14.0 + 130.0, view.x - 130.0)
	_spinners[0].call("seat", middle - 122.0, view.y - 74.0, 116.0, 44.0, k)
	_spinners[1].call("seat", middle + 6.0, view.y - 74.0, 116.0, 44.0, k)


func _paint() -> void:
	SHEET.frame(card, Rect2(Vector2.ZERO, card.size), "Try On" if trying else "Wardrobe", LOOK.PINK, k)


func _turn_page(shirts: bool) -> void:
	_shirts = shirts
	_tabs[0].set("faded", not shirts)
	_tabs[1].set("faded", shirts)
	for tab in _tabs:
		tab.queue_redraw()
	if _style != null:
		_tabs[1].call("change", "", "Shorts" if _style.gender == "m" else "Bottoms", LOOK.ORANGE, false)
	for old in _cells:
		_grid.remove_child(old)
		old.queue_free()
	_cells.clear()
	var rows := _tops if shirts else _bottoms
	for index in rows.size():
		_cells.append(_make_cell(rows[index], index))
	fit()
	_show_worn.call_deferred()


func _make_cell(item: Dictionary, index: int) -> Button:
	var cell := Button.new()
	cell.focus_mode = Control.FOCUS_NONE
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	cell.tooltip_text = String(item.get("name", ""))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		cell.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	ToonGui.button_sounds(cell)
	cell.set_meta("item", item)
	cell.pressed.connect(_pick.bind(index))
	cell.draw.connect(_draw_cell.bind(cell, index))
	_grid.add_child(cell)
	return cell


func _draw_cell(cell: Button, index: int) -> void:
	var on := index == (_top if _shirts else _bottom)
	SHEET.slot(cell, Rect2(Vector2.ZERO, cell.size), LOOK.GREEN if on else (LOOK.ORANGE if cell.is_hovered() else Color(0.82, 0.68, 0.45)), k)
	var shot := cell.get_meta("shot") as Texture2D if cell.has_meta("shot") else null
	if shot != null:
		cell.draw_texture_rect(shot, Rect2(Vector2.ZERO, cell.size).grow(-9.0 * k), false)
	if on:
		var hub := Vector2(cell.size.x - 16.0 * k, 16.0 * k)
		cell.draw_circle(hub, 11.0 * k, LOOK.GREEN.darkened(0.3), true, -1.0, true)
		LOOK.icon(cell, "yes", hub, 8.0 * k)


## Scrolls to what the Toon has on.
func _show_worn() -> void:
	await get_tree().process_frame
	var index := _top if _shirts else _bottom
	if index >= 0 and index < _cells.size():
		_scroll.scroll_vertical = int(_cells[index].position.y - _scroll.size.y * 0.5 + _cells[index].size.y * 0.5)


func _pick(index: int) -> void:
	if _shirts:
		_top = index
	else:
		_bottom = index
	_show_choice()


func _process(delta: float) -> void:
	if _spin != 0.0 and _actor != null and is_instance_valid(_actor):
		_heading += rad_to_deg(_spin * delta)
		_apply_heading(_heading)
	# Deferred so this runs after the follow camera's _process. Otherwise that
	# camera turns to stay behind the toon and the front never comes around.
	if _hold_cam:
		_pin_camera.call_deferred()
	# Only the clothes in view need a picture.
	var window := _scroll.get_global_rect()
	for cell in _cells:
		if not cell.has_meta("shot") and window.intersects(cell.get_global_rect()):
			var item := cell.get_meta("item") as Dictionary
			var shot := _booth.call("shot", _MODEL.key(item), _MODEL.make.bind(item), _MODEL.angle(item)) as Texture2D
			if shot != null:
				cell.set_meta("shot", shot)
				cell.queue_redraw()


func _remember_camera() -> void:
	var camera := _find_camera()
	if camera == null:
		return
	_frozen_cam = camera
	_frozen_xform = camera.global_transform
	_frozen_top = camera.top_level


func _find_camera() -> Camera3D:
	if _actor == null or not is_instance_valid(_actor):
		return null
	var body := _actor.get_parent()
	var scene := body.get_parent() if body != null else null
	if scene == null:
		return null
	return scene.get_node_or_null("ToonCamera") as Camera3D


func _pin_camera() -> void:
	if not _hold_cam or _frozen_cam == null or not is_instance_valid(_frozen_cam):
		return
	# top_level keeps a parent rotation from dragging the camera after this write.
	_frozen_cam.top_level = true
	_frozen_cam.global_transform = _frozen_xform


func _release_camera() -> void:
	_hold_cam = false
	if _frozen_cam == null or not is_instance_valid(_frozen_cam):
		return
	_frozen_cam.top_level = _frozen_top
	_frozen_cam = null


func _shuffle() -> void:
	if _tops.size() > 0:
		_top = randi() % _tops.size()
	if _bottoms.size() > 0:
		_bottom = randi() % _bottoms.size()
	_show_choice()
	_show_worn()


func _show_choice() -> void:
	if _style == null:
		return
	if _top >= 0 and _top < _tops.size():
		_wear(_tops[_top])
	if _bottom >= 0 and _bottom < _bottoms.size():
		_wear(_bottoms[_bottom])
	for cell in _cells:
		cell.queue_redraw()


func _wear(item: Dictionary) -> void:
	var skirt_before := _style.wears_skirt()
	if String(item.get("piece", "")) == "shirt":
		_style.top_tex = int(item.get("tex", _style.top_tex))
		_style.top_color = int(item.get("color", _style.top_color))
		_style.top_map = String(item.get("map", ""))
		_style.sleeve_map = String(item.get("sleeve", ""))
	else:
		_style.bot_tex = int(item.get("tex", _style.bot_tex))
		_style.bot_color = int(item.get("color", _style.bot_color))
		_style.bottom_map = String(item.get("map", ""))
		if _style.torso.length() > 1:
			_style.torso = _style.torso.substr(0, 1) + ("d" if bool(item.get("skirt", false)) else "s")
	if _actor == null or not is_instance_valid(_actor):
		return
	var heading := _read_heading()
	if _style.wears_skirt() != skirt_before:
		_actor.show_style(_style)
		_actor.wear_accessories(_CLOSET.accessory_ids())
		_apply_heading(heading)
	else:
		_actor.recolor(_style)


func _done() -> void:
	if trying:
		_cancel()
		return
	var shirt: Dictionary = _tops[_top] if _top >= 0 and _top < _tops.size() else {}
	var bottom: Dictionary = _bottoms[_bottom] if _bottom >= 0 and _bottom < _bottoms.size() else {}
	_CLOSET.wear_outfit(_style, shirt, bottom)
	_kept = true
	_close()


func _cancel() -> void:
	_restore()
	_kept = false
	_close()


func _escape() -> void:
	_cancel()


func _close() -> void:
	_spin = 0.0
	_apply_heading(_first_heading)
	_release_camera()
	shut.emit()
	queue_free()


func _restore() -> void:
	if _style == null:
		return
	var skirt_before := _style.wears_skirt()
	_style.top_tex = int(_snap.get("top_tex", _style.top_tex))
	_style.top_color = int(_snap.get("top_color", _style.top_color))
	_style.top_map = String(_snap.get("top_map", ""))
	_style.sleeve_map = String(_snap.get("sleeve_map", ""))
	_style.bot_tex = int(_snap.get("bot_tex", _style.bot_tex))
	_style.bot_color = int(_snap.get("bot_color", _style.bot_color))
	_style.bottom_map = String(_snap.get("bottom_map", ""))
	_style.torso = String(_snap.get("torso", _style.torso))
	if _actor == null or not is_instance_valid(_actor):
		return
	var heading := _read_heading()
	if _style.wears_skirt() != skirt_before:
		_actor.show_style(_style)
		_actor.wear_accessories(_CLOSET.accessory_ids())
		_apply_heading(heading)
	else:
		_actor.recolor(_style)


func _read_heading() -> float:
	if _actor == null or not is_instance_valid(_actor):
		return _heading
	var forward := _actor.transform.basis.orthonormalized().y
	return rad_to_deg(atan2(forward.x, -forward.z))


func _apply_heading(heading: float) -> void:
	_heading = heading
	var host := _turn_host()
	if host != null:
		host.turn_toon(heading)


func _turn_host() -> Node:
	if _actor == null or not is_instance_valid(_actor):
		return null
	var body := _actor.get_parent()
	var scene := body.get_parent() if body != null else null
	if scene == null:
		return null
	for child in scene.get_children():
		if child.has_method("turn_toon"):
			return child
	return null


func _snapshot(style: ToonStyle) -> Dictionary:
	if style == null:
		return {}
	return {
		"top_tex": style.top_tex,
		"top_color": style.top_color,
		"top_map": style.top_map,
		"sleeve_map": style.sleeve_map,
		"bot_tex": style.bot_tex,
		"bot_color": style.bot_color,
		"bottom_map": style.bottom_map,
		"torso": style.torso,
		"piece_shirt": "shirt",
		"piece_bottom": "bottom",
	}


func _place_current(rows: Array[Dictionary], snap: Dictionary, piece: String) -> int:
	var found := _index_of(rows, snap, piece)
	if found >= 0:
		return found
	var shirt := piece == "shirt"
	rows.insert(0, {
		"kind": "clothing",
		"id": -1,
		"name": "Current",
		"piece": piece,
		"tex": int(snap.get("top_tex" if shirt else "bot_tex", 0)),
		"color": int(snap.get("top_color" if shirt else "bot_color", 0)),
		"map": String(snap.get("top_map" if shirt else "bottom_map", "")),
		"sleeve": String(snap.get("sleeve_map", "")) if shirt else "",
		"skirt": String(snap.get("torso", "")).ends_with("d"),
	})
	return 0


func _index_of(rows: Array[Dictionary], snap: Dictionary, piece: String) -> int:
	var tex := int(snap.get("top_tex" if piece == "shirt" else "bot_tex", -1))
	var color := int(snap.get("top_color" if piece == "shirt" else "bot_color", -1))
	var path := String(snap.get("top_map" if piece == "shirt" else "bottom_map", ""))
	for index in rows.size():
		var item := rows[index]
		if int(item.get("tex", -2)) == tex and int(item.get("color", -2)) == color and String(item.get("map", "")) == path:
			return index
	return -1


static func _all_clothes(gender: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_ISSUE))
	var tops: Array[Dictionary] = []
	var bottoms: Array[Dictionary] = []
	var seen := {}
	var piles: Array = []
	if parsed is Dictionary:
		var data: Dictionary = parsed
		if data.has("clothes"):
			piles.append(data.get("clothes", []))
		else:
			piles.append_array(data.get("weeks", []))
			for month in data.get("months", []):
				if month is Dictionary:
					piles.append((month as Dictionary).get("items", []))
	for pile in piles:
		if pile is not Array:
			continue
		for item in pile:
			if item is not Dictionary:
				continue
			if String(item.get("kind", "")) != "clothing":
				continue
			var item_gender := String(item.get("gender", ""))
			if item_gender != "" and gender != "" and item_gender != gender:
				continue
			var key := str(int(item.get("id", -1))) + ":" + str(int(item.get("color", 0)))
			if seen.has(key):
				continue
			seen[key] = true
			var copy: Dictionary = item.duplicate()
			if String(copy.get("piece", "")) == "shirt":
				tops.append(copy)
			else:
				bottoms.append(copy)
	tops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.get("name", "")) < String(b.get("name", "")))
	bottoms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.get("name", "")) < String(b.get("name", "")))
	return {"tops": tops, "bottoms": bottoms}
