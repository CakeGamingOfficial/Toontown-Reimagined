extends Node

## Tells the player what to do next in the Toontorial: a card at the top of the screen, a
## bouncing arrow over the place to go, and an arrow at the edge of the screen when that
## place is out of view. It asks the Toontorial for the goal on every frame, so it is right
## however the player got there. Someone who has finished before also gets a Skip button.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _KEYS := preload("res://scenes/shticker/keybinds.gd")
const _STAGE := preload("res://scenes/interiors/tutorial_stage.gd")
const _ARROW := preload("res://assets/interiors/toontorial/dress_arrow.glb")
const _DING := "res://assets/audio/sfx/GUI_balloon_popup.ogg"
const STEPS := 6

var _host: Node
var _camera: Camera3D
var _card: Card
var _edge: Edge
var _arrow: Node3D
var _ring: MeshInstance3D
var _skip: Control
var _clock := 0.0
var _shown := ""
var _on_pad := false


func setup(host: Node, camera: Camera3D, may_skip: bool) -> void:
	_host = host
	_camera = camera
	var hud := host.call("hud") as CanvasLayer
	_edge = Edge.new()
	hud.add_child(_edge)
	_card = Card.new()
	_card.name = "GoalCard"
	hud.add_child(_card)
	_arrow = _ARROW.instantiate() as Node3D
	_arrow.name = "GoalArrow"
	host.add_child(_arrow)
	for mesh: Node in _arrow.find_children("*", "MeshInstance3D", true, false):
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		paint.vertex_color_is_srgb = true
		# A faint copy shows through whatever stands in the way.
		var ghost := paint.duplicate() as StandardMaterial3D
		ghost.no_depth_test = true
		ghost.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ghost.vertex_color_use_as_albedo = false
		ghost.albedo_color = Color(1.0, 0.85, 0.3, 0.35)
		paint.next_pass = ghost
		(mesh as MeshInstance3D).material_override = paint
	_ring = MeshInstance3D.new()
	_ring.name = "GoalRing"
	var hoop := TorusMesh.new()
	hoop.inner_radius = 1.5
	hoop.outer_radius = 1.85
	hoop.rings = 40
	hoop.ring_segments = 6
	_ring.mesh = hoop
	var gold := StandardMaterial3D.new()
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gold.albedo_color = Color(1.0, 0.82, 0.2, 0.8)
	_ring.material_override = gold
	host.add_child(_ring)
	if may_skip:
		var button := _FORM.Push.new("Skip Toontorial", _FORM.YELLOW)
		button.name = "SkipToontorial"
		button.mouse_filter = Control.MOUSE_FILTER_STOP
		button.pressed.connect(_ask_skip)
		hud.add_child(button)
		_skip = button
	_hide_all()


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
		_on_pad = true
	elif event is InputEventKey or event is InputEventMouseButton:
		_on_pad = false


func _process(delta: float) -> void:
	if _host == null or _camera == null:
		return
	_clock += delta
	var goal := _host.call("guide_goal") as Dictionary
	var view := _camera.get_viewport().get_visible_rect().size
	if _skip != null:
		_skip.visible = bool(_host.call("may_skip_now"))
		var tall := view.y * 0.055
		(_skip as _FORM.Push).put(Rect2(view.x - tall * 5.2 - view.y * 0.02, view.y * 0.145, tall * 5.2, tall), int(tall * 0.5))
	if goal.is_empty():
		_hide_all()
		return
	var id := String(goal["id"])
	var low := bool(goal.get("low", false))
	_card.visible = true
	_card.put(view, String(goal["words"]), int(goal.get("step", 0)), _keys(goal), low, float(goal.get("side", 0.5)))
	if id != _shown:
		if _shown != "":
			ToonGui.play_sfx(self, _DING)
		_shown = id
		_STAGE.pop(_card)
	var spot := goal.get("spot", Vector3.INF) as Vector3
	if not spot.is_finite():
		_arrow.visible = false
		_ring.visible = false
		_edge.visible = false
		return
	_point(spot, goal.get("ground", spot) as Vector3, view)


func _point(spot: Vector3, ground: Vector3, view: Vector2) -> void:
	var away := _camera.global_position.distance_to(spot)
	var big := clampf(away / 24.0, 0.55, 2.4)
	_arrow.visible = true
	_arrow.scale = Vector3.ONE * big * 0.8
	_arrow.global_position = spot + Vector3.UP * (absf(sin(_clock * 3.4)) * 0.9 * big)
	# It turns to face the camera and sways, so it always reads as an arrow.
	var flat := _camera.global_position - spot
	_arrow.rotation = Vector3(0.0, atan2(flat.x, flat.z) + sin(_clock * 1.7) * 0.45, 0.0)
	_ring.visible = ground != spot
	_ring.global_position = ground + Vector3.UP * 0.12
	var pulse := fposmod(_clock * 0.7, 1.0)
	_ring.scale = Vector3(1.0 + pulse * 0.6, 0.12, 1.0 + pulse * 0.6)
	(_ring.material_override as StandardMaterial3D).albedo_color.a = 0.85 * (1.0 - pulse)
	var behind := _camera.is_position_behind(spot)
	var at := _camera.unproject_position(spot)
	var room := Rect2(Vector2.ZERO, view).grow(-view.y * 0.04)
	_edge.visible = behind or not room.has_point(at)
	if _edge.visible:
		var local := _camera.global_transform.affine_inverse() * spot
		var way := Vector2(local.x, -local.y)
		if behind:
			# Turning is quicker than flipping over, so a place behind points to a side.
			way = Vector2(signf(local.x) if absf(local.x) > 0.01 else 1.0, 0.0)
		_edge.aim(view, way.normalized(), _clock)


func _keys(goal: Dictionary) -> Array:
	var out: Array = []
	for hint: String in goal.get("keys", PackedStringArray()):
		match hint:
			"move":
				if _on_pad:
					out.append([PackedStringArray(["Left Stick"]), "Move"])
				else:
					out.append([PackedStringArray([_KEYS.label("forward"), _KEYS.label("left"), _KEYS.label("back"), _KEYS.label("right")]), "Move"])
			"jump":
				out.append([PackedStringArray([_KEYS.pad_label("jump") if _on_pad else _KEYS.label("jump")]), "Jump"])
			"look":
				out.append([PackedStringArray(["Right Stick" if _on_pad else "Drag Mouse"]), "Look"])
			"walk":
				out.append([PackedStringArray(["Left Stick" if _on_pad else _KEYS.label("forward")]), "Walk through"])
	return out


func _hide_all() -> void:
	_card.visible = false
	_edge.visible = false
	_arrow.visible = false
	_ring.visible = false


func _ask_skip() -> void:
	var hud := _host.call("hud") as CanvasLayer
	if hud.get_node_or_null("SkipAsk") != null:
		return
	var skip: bool = await ask(hud, "Skip the rest?", "You will go straight to Toontown Central with your gags, Shticker Book and first ToonTask.", "Keep Playing", "Skip")
	if skip and is_inside_tree():
		_host.call("skip_toontorial")


## Two answers on a card. The second one comes back as true.
static func ask(hud: CanvasLayer, heading: String, words: String, no: String, yes: String) -> bool:
	var card := Ask.new()
	card.name = "SkipAsk"
	card.setup(heading, words, no, yes)
	hud.add_child(card)
	var picked: bool = await card.picked
	card.queue_free()
	return picked


## The goal, on a ribboned card with the keys that help under it.
class Card extends Control:
	var _words := ""
	var _step := 0
	var _hints: Array = []
	var _px := 20

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 12

	func put(view: Vector2, words: String, step: int, hints: Array, low: bool, side: float) -> void:
		var px := maxi(int(view.y * 0.034), 13)
		var font := ToonGui.font()
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		var row := 0.0
		for hint: Array in hints:
			row += _hint_wide(hint, px)
		wide = minf(maxf(maxf(wide, row), px * 9.0) + px * 2.4, view.x * 0.62)
		var tall := px * (2.3 + (1.7 if not hints.is_empty() else 0.0)) + (px * 0.5 if step > 0 else 0.0)
		var at := Vector2(clampf(view.x * side - wide * 0.5, view.y * 0.02, view.x - wide - view.y * 0.02), view.y * 0.045)
		if low:
			at.y = view.y * 0.975 - tall
		if position != at or size != Vector2(wide, tall) or words != _words or step != _step or str(hints) != str(_hints):
			position = at
			size = Vector2(wide, tall)
			_words = words
			_step = step
			_hints = hints
			_px = px
			queue_redraw()

	func _hint_wide(hint: Array, px: int) -> float:
		var small := int(px * 0.72)
		var wide := px * 0.9
		for cap: String in hint[0]:
			wide += maxf(ToonGui.font().get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + px * 0.6, px * 1.25) + px * 0.14
		return wide + ToonGui.font().get_string_size(String(hint[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + px * 0.3

	func _draw() -> void:
		var tint: Color = _FORM.BLUE
		_ART.blob(self, Rect2(Vector2(3.0, 5.0), size), _px * 0.7, Color(0.0, 0.0, 0.0, 0.28), Color(0.0, 0.0, 0.0, 0.28))
		_ART.shape(self, Rect2(Vector2.ZERO, size), _px * 0.7, tint.lightened(0.3), tint.darkened(0.1), _ART.INK, 2.4)
		_ART.blob(self, Rect2(Vector2.ZERO, size).grow(-_px * 0.18), _px * 0.55, Color.WHITE, _ART.PAPER)
		var y := _px * 1.15
		if _step > 0:
			_FORM.ribbon(self, "Step %d of %d" % [_step, STEPS], Vector2(size.x * 0.5, 0.0), int(_px * 0.85), _FORM.RED)
			y += _px * 0.5
		_ART.write(self, _words, Vector2(size.x * 0.5, y), _px, size.x - _px * 1.4, _FORM.INK)
		if _hints.is_empty():
			return
		var small := int(_px * 0.72)
		var row := 0.0
		for hint: Array in _hints:
			row += _hint_wide(hint, _px)
		var squeeze := minf(1.0, (size.x - _px) / row)
		var x := (size.x - row * squeeze) * 0.5 + _px * 0.45 * squeeze
		y += _px * 1.6
		for hint: Array in _hints:
			for cap: String in hint[0]:
				var wide := maxf(ToonGui.font().get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x + _px * 0.6, _px * 1.25) * squeeze
				var key := Rect2(x, y - _px * 0.62, wide, _px * 1.24)
				_ART.shape(self, Rect2(key.position + Vector2(0.0, _px * 0.12), key.size), _px * 0.3, _FORM.INK, _FORM.INK, _FORM.INK, 1.5)
				_ART.shape(self, key, _px * 0.3, Color.WHITE, _FORM.YELLOW.lightened(0.45), _FORM.INK, 1.8)
				_ART.write(self, cap, key.get_center(), small, wide - 4.0, _FORM.INK)
				x += wide + _px * 0.14 * squeeze
			var said := ToonGui.font().get_string_size(String(hint[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, small).x * squeeze
			_ART.write(self, String(hint[1]), Vector2(x + _px * 0.15, y), small, said + 2.0, _FORM.INK, Color.TRANSPARENT, 0, 0.0)
			x += said + _px * 1.2 * squeeze


## A gold arrow at the edge of the screen.
class Edge extends Control:
	var _way := Vector2.RIGHT
	var _by := 20.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		z_index = 11

	func aim(view: Vector2, way: Vector2, clock: float) -> void:
		_way = way
		_by = view.y * 0.05
		var half := view * 0.5 - Vector2.ONE * _by * 2.0
		var reach := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
		position = view * 0.5 + way * (reach + sin(clock * 6.0) * _by * 0.25)
		queue_redraw()

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, _way.angle(), Vector2.ONE)
		var shape := PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.0, -0.9), Vector2(0.0, -0.4), Vector2(-0.95, -0.4), Vector2(-0.95, 0.4), Vector2(0.0, 0.4), Vector2(0.0, 0.9)])
		var points := PackedVector2Array()
		for point in shape:
			points.append(point * _by)
		draw_colored_polygon(points, _FORM.YELLOW)
		points.append(points[0])
		points.append(points[1])
		draw_polyline(points, _ART.INK, maxf(_by * 0.14, 2.0), true)
		draw_line(Vector2(-0.8, -0.2) * _by, Vector2(0.1, -0.2) * _by, Color(1.0, 1.0, 1.0, 0.7), _by * 0.14, true)


class Ask extends ColorRect:
	signal picked(yes: bool)

	var _heading := ""
	var _words := ""
	var _no: Control
	var _yes: Control
	var _area := Rect2()
	var _px := 20

	func setup(heading: String, words: String, no: String, yes: String) -> void:
		_heading = heading
		_words = words
		color = Color(0.0, 0.0, 0.0, 0.45)
		mouse_filter = Control.MOUSE_FILTER_STOP
		z_index = 80
		set_anchors_preset(Control.PRESET_FULL_RECT)
		_no = _FORM.Push.new(no, _FORM.BLUE)
		_no.name = "No"
		_yes = _FORM.Push.new(yes, _FORM.YELLOW)
		_yes.name = "Yes"
		(_no as BaseButton).pressed.connect(func() -> void: picked.emit(false))
		(_yes as BaseButton).pressed.connect(func() -> void: picked.emit(true))
		add_child(_no)
		add_child(_yes)
		resized.connect(_layout)

	func _ready() -> void:
		_layout.call_deferred()

	func _layout() -> void:
		var view := get_viewport_rect().size
		_px = maxi(int(view.y * 0.038), 14)
		var card := Vector2(minf(_px * 22.0, view.x * 0.9), _px * 10.5)
		_area = Rect2((view - card) * 0.5, card)
		var wide := card.x * 0.42
		var y := _area.end.y - _px * 3.1
		(_no as _FORM.Push).put(Rect2(_area.position.x + card.x * 0.06, y, wide, _px * 2.1), _px)
		(_yes as _FORM.Push).put(Rect2(_area.end.x - card.x * 0.06 - wide, y, wide, _px * 2.1), _px)
		queue_redraw()

	func _input(event: InputEvent) -> void:
		# The scene behind the card must not hear Enter or Escape meant for it.
		if event is InputEventKey and (event as InputEventKey).pressed:
			var code := (event as InputEventKey).keycode
			get_viewport().set_input_as_handled()
			if code == KEY_ESCAPE:
				picked.emit(false)

	func _draw() -> void:
		_ART.card(self, _area, _px * 0.9, _FORM.BLUE, _px * 0.26)
		_FORM.ribbon(self, _heading, Vector2(_area.get_center().x, _area.position.y), int(_px * 1.1), _FORM.RED)
		var lines := ToonGui.wrap_words(ToonGui.font(), _words, _px, _area.size.x - _px * 3.0).split("\n")
		var y := _area.position.y + _px * 4.2 - (lines.size() - 1) * _px * 0.68
		for line in lines:
			_ART.write(self, line, Vector2(_area.get_center().x, y), _px, _area.size.x - _px * 2.0, _FORM.INK)
			y += _px * 1.36
