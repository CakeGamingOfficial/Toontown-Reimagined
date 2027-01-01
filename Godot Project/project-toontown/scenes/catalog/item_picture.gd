extends Control

## The picture of one catalog item. Things with a model turn slowly on the spot when
## `spin` is on, and are a still picture otherwise. The rest are drawn.

const _SharpView := preload("res://scenes/gui/sharp_view.gd")
const _MODEL := preload("res://scenes/catalog/item_model.gd")
const _AHEAD := preload("res://scenes/battle/load_ahead.gd")
const _TAGS := preload("res://scenes/toons/tag_looks.gd")
const _SURFACES := preload("res://scenes/interiors/house_surfaces.gd")
const _LOOK := preload("res://scenes/friends/friend_art.gd")
const _SHEET := preload("res://scenes/gui/bright_card.gd")
const _TURN := 0.63
const _FUR := {
	"Doodle": _LOOK.TEAL, "Furious": Color(1.0, 0.45, 0.3), "Angry": Color(1.0, 0.45, 0.3), "Confused": Color(0.75, 0.6, 1.0),
	"Think": Color(0.55, 0.78, 1.0), "Bored": Color(0.72, 0.8, 0.72), "Cringe": Color(0.6, 0.85, 0.5), "Dance": Color(1.0, 0.6, 0.8),
}

## Takes the still pictures. See house_pictures.gd.
var _letters: Font
var booth: SubViewport
var spin := false
var item: Dictionary = {}

var _window: _SharpView
var _table: Node3D
var _seen: Texture2D
## Files of a pair of gloves that are still being read, and the ones that are here. A page full of
## gloves would hold up the game if they were all read at once.
var _coming: Array[String] = []
var _here: Array[Resource] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_item(what: Dictionary) -> void:
	item = what
	_seen = null
	if _table != null:
		for old in _table.get_children():
			_table.remove_child(old)
			old.free()
	var live := spin and _MODEL.has_model(item)
	if live and _window == null:
		_make_window()
	if _window != null:
		_window.visible = live
	if live:
		match String(item.get("kind", "")):
			"clothing":
				_table.rotation.y = 0.35 + PI
			"gloves":
				_table.rotation.y = -0.6  # The back of the hand comes around first.
			"doodle":
				_table.rotation.y = 0.35 + (PI if int(item.get("id", 0)) < 200 else 0.0)
			_:
				_table.rotation.y = 0.35
	_here.clear()
	_coming.clear()
	if String(item.get("kind", "")) == "gloves":
		_coming = _MODEL.files(item)
		for path in _coming:
			_AHEAD.ask(path)
	if live and _arrived():
		_stand()
	queue_redraw()


func _stand() -> void:
	var model := _MODEL.make(item)
	if model != null:
		_table.add_child(model)
		_center(model)


## Whether every file the item needs is here.
func _arrived() -> bool:
	for path in _coming:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return false
	for path in _coming:
		_here.append(_AHEAD.take(path))
	_coming.clear()
	return true


func _process(delta: float) -> void:
	if not _coming.is_empty():
		if not is_visible_in_tree() or not _arrived():
			return
		if _window != null and _window.visible:
			_stand()
	if _window != null and _window.visible:
		_table.rotation.y += delta * _TURN
	elif _seen == null and booth != null and _MODEL.has_model(item) and is_visible_in_tree():
		_seen = booth.call("shot", _MODEL.key(item), _MODEL.make.bind(item), _MODEL.angle(item)) as Texture2D
		if _seen != null:
			queue_redraw()


func _make_window() -> void:
	_window = _SharpView.new()
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_window)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	view.handle_input_locally = false
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_window.add_child(view)
	var pitch := Node3D.new()
	pitch.rotation.x = deg_to_rad(20.0)
	view.add_child(pitch)
	_table = Node3D.new()
	pitch.add_child(_table)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.1
	camera.position = Vector3(0.0, 0.0, 6.0)
	view.add_child(camera)
	booth.call("light", view)


## Sits the model in the middle of the table, small enough to turn without being cut off.
func _center(model: Node3D) -> void:
	var into := _table.global_transform.affine_inverse()
	var bounds := AABB()
	var found := false
	var meshes: Array[Node] = model.find_children("*", "MeshInstance3D", true, false)
	for node in meshes:
		var mesh := node as MeshInstance3D
		if mesh.mesh == null or not mesh.visible:
			continue
		var part := into * mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(part) if found else part
		found = true
	if not found:
		return
	var hub := bounds.get_center()
	var half := bounds.size * 0.5
	var reach := maxf(Vector2(half.x, half.z).length(), half.y * cos(0.35) + Vector2(half.x, half.z).length() * sin(0.35))
	var small := 1.0 / maxf(reach, 0.001)
	if String(item.get("kind", "")) == "gloves":
		small *= 1.18  # Fingers are round, so the corners of the box around them stay empty.
	model.transform = Transform3D(Basis.from_scale(Vector3.ONE * small), -hub * small) * model.transform


func _draw() -> void:
	if size.x < 4.0 or item.is_empty() or (_window != null and _window.visible):
		return
	var hub := size * 0.5
	var r := minf(size.x, size.y) * 0.5
	match "model" if _MODEL.has_model(item) else String(item.get("kind", "")):
		"wallpaper", "flooring", "moulding", "wainscoting":
			_swatch(Rect2(Vector2(size.x * 0.5 - r * 0.95, r * 0.12), Vector2(r * 1.9, r * 1.76)))
		"phrase":
			var rim := _LOOK.BLUE
			draw_colored_polygon(PackedVector2Array([hub + Vector2(-0.5, 0.2) * r, hub + Vector2(-0.6, 0.85) * r, hub + Vector2(0.1, 0.3) * r]), rim)
			_LOOK.ART.blob(self, Rect2(hub + Vector2(-0.92, -0.68) * r, Vector2(1.84, 1.1) * r), r * 0.4, rim, rim)
			_LOOK.ART.blob(self, Rect2(hub + Vector2(-0.85, -0.61) * r, Vector2(1.7, 0.96) * r), r * 0.34, Color.WHITE, Color(0.86, 0.94, 1.0))
			for dot: int in 3:
				draw_circle(hub + Vector2((dot - 1) * 0.45, -0.13) * r, r * 0.13, rim, true, -1.0, true)
		"emote", "trick":
			_face(hub, r * 0.82, "Doodle" if String(item["kind"]) == "trick" else String(item.get("name", "")))
		"accessory":
			_TAGS.picture(self, int(item.get("id", -1)), hub, r)
		"nametag":
			var tag := Rect2(hub + Vector2(-0.95, -0.4) * r, Vector2(1.9, 0.8) * r)
			_LOOK.ART.blob(self, tag, r * 0.3, _LOOK.PURPLE, _LOOK.PURPLE)
			_LOOK.ART.blob(self, tag.grow(-r * 0.07), r * 0.24, Color.WHITE, Color(0.93, 0.89, 1.0))
			# Kept, since letters turn to blocks once their font is let go.
			_letters = load(String(item.get("font", ""))) as Font if ResourceLoader.exists(String(item.get("font", ""))) else null
			_LOOK.ART.write(self, "Toon", hub, int(r * 0.62), tag.size.x * 0.82, _LOOK.INK, Color.TRANSPARENT, 0, 0.5, _letters)
		"pole":
			var tip := hub + Vector2(0.55, -0.8) * r
			draw_line(hub + Vector2(-0.7, 0.75) * r, tip, Color(0.45, 0.26, 0.1), r * 0.13, true)
			draw_line(hub + Vector2(-0.7, 0.75) * r, hub + Vector2(-0.45, 0.44) * r, _LOOK.RED, r * 0.22, true)
			draw_circle(hub + Vector2(-0.3, 0.42) * r, r * 0.17, _LOOK.GREY.darkened(0.25), true, -1.0, true)
			draw_line(tip, hub + Vector2(0.66, 0.35) * r, _LOOK.INK, maxf(r * 0.03, 1.0), true)
			draw_arc(hub + Vector2(0.55, 0.35) * r, r * 0.12, 0.0, PI, 12, _LOOK.INK, r * 0.05, true)
			draw_circle(hub + Vector2(0.62, 0.0) * r, r * 0.13, _LOOK.RED, true, -1.0, true)
		"rental":
			var barrel := PackedVector2Array([hub + Vector2(-0.6, 0.2) * r, hub + Vector2(0.45, -0.75) * r, hub + Vector2(0.85, -0.3) * r, hub + Vector2(-0.2, 0.62) * r])
			draw_colored_polygon(barrel, _LOOK.BLUE)
			draw_line(barrel[1], barrel[2], _LOOK.YELLOW, r * 0.16, true)
			draw_circle(hub + Vector2(-0.4, 0.4) * r, r * 0.34, _LOOK.BLUE, true, -1.0, true)
			draw_circle(hub + Vector2(-0.12, 0.52) * r, r * 0.32, _LOOK.RED.darkened(0.25), true, -1.0, true)
			draw_circle(hub + Vector2(-0.12, 0.52) * r, r * 0.21, _LOOK.YELLOW, true, -1.0, true)
		"garden":
			var sack := Rect2(hub + Vector2(-0.58, -0.62) * r, Vector2(1.16, 1.4) * r)
			_LOOK.ART.blob(self, sack, r * 0.22, Color(0.62, 0.42, 0.2), Color(0.45, 0.28, 0.12))
			_LOOK.ART.blob(self, Rect2(sack.position - Vector2(0.06, 0.14) * r, Vector2(1.28, 0.32) * r), r * 0.14, Color(0.75, 0.54, 0.3), Color(0.6, 0.4, 0.2))
			draw_circle(hub + Vector2(0.0, 0.2) * r, r * 0.4, _SHEET.PAPER, true, -1.0, true)
			for side: float in [-1.0, 1.0]:
				draw_line(hub + Vector2(0.0, 0.42) * r, hub + Vector2(side * 0.22, 0.02) * r, _LOOK.GREEN, r * 0.15, true)
		_:
			if _seen != null:
				draw_texture_rect(_seen, Rect2(hub - Vector2.ONE * r, Vector2.ONE * r * 2.0), false)


func _swatch(area: Rect2) -> void:
	var paper := _SURFACES.swatch("%s:%d" % [String(item["kind"]), int(item.get("id", -1))])
	var tile := paper.get("texture") as Texture2D
	var tint := paper["color"] as Color
	draw_rect(area.grow(size.x * 0.015), _SHEET.RIM)
	draw_rect(area, tint)
	if tile == null:
		return
	var ratio := area.size.x / area.size.y
	var bit := Vector2(tile.get_width(), tile.get_width() / ratio)
	if bit.y > tile.get_height():
		bit = Vector2(tile.get_height() * ratio, tile.get_height())
	draw_texture_rect_region(tile, area, Rect2(Vector2.ZERO, bit), tint)


## A grinning Toon face, or a doodle's with its tongue out.
func _face(hub: Vector2, r: float, mood: String) -> void:
	var doodle := mood == "Doodle"
	var cross := mood in ["Furious", "Angry"]
	var fur: Color = _FUR.get(mood, _LOOK.YELLOW)
	for side: float in [-1.0, 1.0]:
		draw_circle(hub + Vector2(side * 0.66, -0.62) * r, r * 0.36, fur.darkened(0.25), true, -1.0, true)
		if doodle:
			draw_line(hub + Vector2(side * 0.25, -0.6) * r, hub + Vector2(side * 0.4, -1.1) * r, _LOOK.PINK, r * 0.12, true)
	draw_circle(hub, r * 0.92, fur.darkened(0.3), true, -1.0, true)
	draw_circle(hub, r * 0.84, fur, true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		draw_circle(hub + Vector2(side * 0.3, -0.22) * r, r * 0.23, Color.WHITE, true, -1.0, true)
		draw_circle(hub + Vector2(side * 0.25, -0.18) * r, r * 0.11, _LOOK.INK, true, -1.0, true)
	for side: float in [-1.0, 1.0]:
		if cross:
			draw_line(hub + Vector2(side * 0.12, -0.4) * r, hub + Vector2(side * 0.56, -0.62) * r, _LOOK.INK, r * 0.1, true)
		elif mood in ["Bored", "Sleepy"]:
			draw_rect(Rect2(hub + Vector2(side * 0.3 - 0.25, -0.47) * r, Vector2(0.5, 0.25) * r), fur.darkened(0.15))
		elif mood in ["Think", "Confused", "Shrug"]:
			draw_line(hub + Vector2(side * 0.14, -0.55 - side * 0.09) * r, hub + Vector2(side * 0.5, -0.55 - side * 0.12) * r, _LOOK.INK, r * 0.09, true)
	if cross or mood in ["Sad", "Cry", "Cringe"]:
		draw_arc(hub + Vector2(0.0, 0.72) * r, r * 0.36, PI + 0.35, TAU - 0.35, 16, _LOOK.INK, r * 0.1, true)
	elif mood in ["Bored", "Sleepy", "Think", "Confused", "Shrug"]:
		draw_line(hub + Vector2(-0.26, 0.42) * r, hub + Vector2(0.26, 0.36) * r, _LOOK.INK, r * 0.1, true)
	elif mood in ["Laugh", "Happy", "Delighted", "Dance", "Applause"]:
		var grin := PackedVector2Array()
		for step in 17:
			grin.append(hub + Vector2(0.0, 0.18) * r + Vector2.RIGHT.rotated(PI * step / 16.0) * r * 0.46)
		draw_colored_polygon(grin, Color(0.5, 0.1, 0.12))
		draw_circle(hub + Vector2(0.0, 0.48) * r, r * 0.14, _LOOK.PINK, true, -1.0, true)
	else:
		draw_arc(hub + Vector2(0.0, 0.1) * r, r * 0.46, 0.25, PI - 0.25, 20, _LOOK.INK, r * 0.1, true)
	if doodle:
		_LOOK.ART.blob(self, Rect2(hub + Vector2(-0.16, 0.5) * r, Vector2(0.32, 0.38) * r), r * 0.15, _LOOK.PINK, _LOOK.PINK)
