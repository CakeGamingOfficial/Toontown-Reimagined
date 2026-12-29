extends RefCounted

## The drawn pieces of the Make a Toon screen: its cards, animal tiles, color
## dots, step trail and name wheels. They match the book's bright controls.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")


## A paper card with a ribbon on top. `seat` puts its contents in place and is
## given the card's size and half the window's height, the unit of this screen.
class Board extends Control:
	var caption := ""
	var tint := _FORM.BLUE
	var seat := Callable()
	var unit := 360.0

	func _init(words := "", color := _FORM.BLUE) -> void:
		caption = words
		tint = color
		mouse_filter = Control.MOUSE_FILTER_STOP
		resized.connect(_settle)

	func _settle() -> void:
		unit = maxf(get_viewport_rect().size.y * 0.5, 1.0) if is_inside_tree() else unit
		if seat.is_valid() and size.x > 4.0:
			seat.call(size, unit)
		queue_redraw()

	func _draw() -> void:
		_ART.card(self, Rect2(Vector2.ZERO, size), unit * 0.07, tint, unit * 0.018)
		if caption != "":
			_FORM.ribbon(self, caption, Vector2(size.x * 0.5, unit * 0.005), int(unit * 0.075), tint)


## A small heading over some choices.
class Heading extends Control:
	var words := ""
	var tint := _FORM.BLUE

	func _init(text := "", color := _FORM.BLUE) -> void:
		words = text
		tint = color
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func put(area: Rect2) -> void:
		position = area.position
		size = area.size
		queue_redraw()

	func _draw() -> void:
		_ART.fit(self, words, Vector2(size.x * 0.5, size.y * 0.5), int(size.y * 0.8), size.x, tint.darkened(0.45))


## One animal, in the toon's own fur.
class Tile extends _FORM.Press:
	var picture: Texture2D
	var fur := Color.WHITE
	var chosen := false

	func paint(color: Color, on: bool) -> void:
		fur = color
		chosen = on
		queue_redraw()

	func _draw() -> void:
		var area := Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0)
		var face := _ART.GOLD.lightened(0.35) if chosen else (tint.lightened(0.55) if lit() else tint.lightened(0.78))
		_ART.shape(self, area, size.y * 0.2, face.lightened(0.4), face, _FORM.INK if chosen else tint.darkened(0.1), maxf(size.y * (0.04 if chosen else 0.025), 1.8))
		var side := size.y * (0.7 if chosen or lit() else 0.62)
		var spot := Rect2(Vector2(size.x * 0.5, size.y * 0.42) - Vector2.ONE * side * 0.5, Vector2.ONE * side)
		# A dark copy behind it keeps pale fur readable on the pale tile.
		draw_texture_rect(picture, spot.grow(side * 0.05), false, _FORM.INK)
		draw_texture_rect(picture, spot, false, fur)
		_ART.fit(self, caption, Vector2(size.x * 0.5, size.y * 0.86), int(size.y * 0.2), size.x - 6.0, _FORM.INK)


## One color. The chosen one is ringed in gold with a tick.
class Dot extends _FORM.Press:
	var color := Color.WHITE
	var chosen := false

	func choose(on: bool) -> void:
		if chosen != on:
			chosen = on
			queue_redraw()

	func _draw() -> void:
		var hub := size * 0.5
		var by := minf(size.x, size.y) * (0.48 if chosen or lit() else 0.42)
		if chosen:
			draw_circle(hub, by, _FORM.INK, true, -1.0, true)
			draw_circle(hub, by * 0.92, _ART.GOLD, true, -1.0, true)
			by *= 0.76
		draw_circle(hub, by, color.darkened(0.45), true, -1.0, true)
		draw_circle(hub, by * 0.9, color, true, -1.0, true)
		draw_circle(hub - Vector2(by * 0.25, by * 0.3), by * 0.28, Color(1.0, 1.0, 1.0, 0.45), true, -1.0, true)
		if chosen:
			var tick := PackedVector2Array([hub + Vector2(-0.42, 0.02) * by, hub + Vector2(-0.1, 0.36) * by, hub + Vector2(0.46, -0.34) * by])
			draw_polyline(tick, _FORM.INK, by * 0.42, true)
			draw_polyline(tick, Color.WHITE, by * 0.22, true)


## Boy or girl: the original badge on a card of its own.
class Pick extends _FORM.Press:
	var picture: Texture2D
	var chosen := false

	func choose(on: bool) -> void:
		chosen = on
		queue_redraw()

	func _draw() -> void:
		var edge := size.y * 0.035
		var area := Rect2(edge, edge, size.x - edge * 2.0, size.y - edge * 2.0)
		if lit():
			area = area.grow(edge * 0.6)
		_ART.card(self, area, size.y * 0.12, _ART.GOLD if chosen else tint, edge * (1.35 if chosen else 1.0))
		var side := minf(size.x * 0.72, size.y * 0.6)
		draw_texture_rect(picture, Rect2(Vector2(size.x * 0.5, size.y * 0.42) - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)
		_ART.fit(self, caption, Vector2(size.x * 0.5, size.y * 0.84), int(size.y * 0.15), size.x * 0.8, tint.darkened(0.45))


## Where the player is in the five steps. A step can be pressed to go to it.
class Trail extends Control:
	signal pressed(step: int)

	var names: PackedStringArray
	var at := 0
	## Every step is open once there is a toon to work on.
	var open := false
	var _over := -1
	var _slide := 0.0
	var _glide: Tween

	func _init(titles: PackedStringArray) -> void:
		names = titles
		mouse_exited.connect(_point.bind(-1))

	func go(step: int, the_ready: bool) -> void:
		at = step
		open = the_ready
		if _glide != null:
			_glide.kill()
		if is_inside_tree() and not is_equal_approx(_slide, float(step)):
			_glide = create_tween()
			_glide.tween_method(_slip, _slide, float(step), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		queue_redraw()

	func _slip(to: float) -> void:
		_slide = to
		queue_redraw()

	func _hub(step: float) -> Vector2:
		return Vector2(size.x * (step + 0.5) / float(names.size()), size.y * 0.4)

	func _point(step: int) -> void:
		if step == _over:
			return
		_over = step
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if step >= 0 and open else Control.CURSOR_ARROW
		if step >= 0 and open:
			ToonGui.play_sfx(self, ToonGui.ROLLOVER_SFX)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		var mouse := event as InputEventMouse
		if mouse == null:
			return
		var step := clampi(int(mouse.position.x / size.x * names.size()), 0, names.size() - 1)
		_point(step)
		var click := event as InputEventMouseButton
		if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if open and step != at:
				ToonGui.play_sfx(self, ToonGui.CLICK_SFX)
				pressed.emit(step)

	func _draw() -> void:
		_ART.shape(self, Rect2(1.0, 1.0, size.x - 2.0, size.y - 2.0), size.y * 0.32, Color(0.2, 0.16, 0.42, 0.86), Color(0.1, 0.08, 0.26, 0.9), Color(1.0, 1.0, 1.0, 0.85), 2.0)
		var by := size.y * 0.23
		draw_line(_hub(0.0), _hub(float(names.size() - 1)), Color(1.0, 1.0, 1.0, 0.25), by * 0.35, true)
		draw_line(_hub(0.0), _hub(_slide), _FORM.GREEN, by * 0.35, true)
		for step in names.size():
			var hub := _hub(float(step))
			var near := clampf(1.0 - absf(_slide - float(step)), 0.0, 1.0)
			var wide := by * lerpf(1.0, 1.28, near) * (1.12 if _over == step and open and step != at else 1.0)
			var face := _FORM.GREEN if step < at else (_FORM.BLUE if open else _FORM.GREY)
			draw_circle(hub, wide, _FORM.INK, true, -1.0, true)
			draw_circle(hub, wide * 0.86, face.lerp(_ART.GOLD, near), true, -1.0, true)
			draw_circle(hub - Vector2(0.0, wide * 0.26), wide * 0.5, Color(1.0, 1.0, 1.0, 0.35), true, -1.0, true)
			if step < at:
				var tick := PackedVector2Array([hub + Vector2(-0.42, 0.02) * wide, hub + Vector2(-0.1, 0.36) * wide, hub + Vector2(0.44, -0.34) * wide])
				draw_polyline(tick, Color.WHITE, wide * 0.24, true)
			else:
				_ART.write(self, str(step + 1), hub, int(wide * 1.25), wide * 2.0, Color.WHITE, _FORM.INK, maxi(int(wide * 0.35), 2))
			_ART.write(self, names[step], Vector2(hub.x, size.y * 0.81), int(size.y * 0.26), size.x / names.size() - 4.0, _ART.GOLD if step == at else Color(1.0, 1.0, 1.0, 0.95 if open else 0.6))


## A list of name parts that turns. Use the arrows, the mouse wheel, a drag or a click.
class Wheel extends Control:
	signal turned(index: int)

	const _SHOWN := 5
	var values := PackedStringArray()
	var index := 0
	var tint := Color.WHITE
	var on := true
	## How far the list still has to roll, in rows.
	var _roll := 0.0
	var _glide: Tween
	var _held := false
	var _dragged := 0.0
	var _over := Vector2(-1.0, -1.0)
	var _again := 0.0
	var _push := 0

	func _init(color := Color.WHITE) -> void:
		tint = color
		clip_contents = true
		mouse_exited.connect(func() -> void:
			_over = Vector2(-1.0, -1.0)
			_push = 0
			queue_redraw()
		)

	func fill(list: PackedStringArray, at: int, live: bool) -> void:
		values = list
		on = live
		index = posmod(at, maxi(values.size(), 1))
		queue_redraw()

	func turn_to(to: int, by: int) -> void:
		index = posmod(to, maxi(values.size(), 1))
		_roll += float(by)
		_ease()

	func _ease() -> void:
		if _glide != null:
			_glide.kill()
		_glide = create_tween()
		_glide.tween_method(_slip, _roll, 0.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	func _slip(to: float) -> void:
		_roll = to
		queue_redraw()

	func _step(by: int) -> void:
		if not on or values.is_empty() or by == 0:
			return
		turn_to(index + by, by)
		turned.emit(index)

	func _cap() -> float:
		return size.y * 0.13

	func _row() -> float:
		return (size.y - _cap() * 2.0) / float(_SHOWN)

	func _process(delta: float) -> void:
		# Holding an arrow keeps the wheel turning.
		if _push == 0:
			return
		_again -= delta
		if _again <= 0.0:
			_again = 0.07
			_step(_push)

	func _gui_input(event: InputEvent) -> void:
		var move := event as InputEventMouseMotion
		if move != null:
			_over = move.position
			if _held and on:
				_dragged += absf(move.relative.y)
				_roll -= move.relative.y / _row()
				while _roll >= 0.5:
					_roll -= 1.0
					index = posmod(index + 1, maxi(values.size(), 1))
					turned.emit(index)
				while _roll <= -0.5:
					_roll += 1.0
					index = posmod(index - 1, maxi(values.size(), 1))
					turned.emit(index)
			queue_redraw()
			return
		var click := event as InputEventMouseButton
		if click == null:
			return
		if click.button_index == MOUSE_BUTTON_WHEEL_UP or click.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			accept_event()
			if click.pressed:
				_step(-1 if click.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			return
		if click.button_index != MOUSE_BUTTON_LEFT:
			return
		accept_event()
		if click.pressed:
			if not on:
				return
			var cap := _cap()
			if click.position.y < cap or click.position.y > size.y - cap:
				_push = -1 if click.position.y < cap else 1
				_again = 0.35
				ToonGui.play_sfx(self, ToonGui.CLICK_SFX)
				_step(_push)
				return
			_held = true
			_dragged = 0.0
			if _glide != null:
				_glide.kill()
			return
		_push = 0
		if not _held:
			return
		_held = false
		if _dragged < 5.0:
			ToonGui.play_sfx(self, ToonGui.CLICK_SFX)
			_step(int((click.position.y - _cap()) / _row()) - 2)
		else:
			_ease()

	func _draw() -> void:
		var cap := _cap()
		var row := _row()
		var bend := size.x * 0.09
		var face := tint if on else Color(0.86, 0.86, 0.9)
		_ART.shape(self, Rect2(1.0, 1.0, size.x - 2.0, size.y - 2.0), bend, face.lightened(0.5), face, _FORM.INK, 2.0)
		var middle := Rect2(3.0, cap + row * 2.0, size.x - 6.0, row)
		if on:
			_ART.blob(self, middle, row * 0.3, _ART.GOLD.lightened(0.45), _ART.GOLD)
		var px := maxi(int(row * 0.68), 6)
		if not on:
			_ART.fit(self, "Off", size * 0.5, px, size.x - 10.0, Color(_FORM.INK, 0.4))
		elif not values.is_empty():
			for line in range(-3, 4):
				var y := cap + row * (2.5 + float(line) + _roll)
				if y < cap + row * 0.35 or y > size.y - cap - row * 0.35:
					continue
				var far := absf(y - size.y * 0.5) / (row * 2.5)
				var hot := _over.x >= 0.0 and absf(_over.y - y) < row * 0.5 and not _held
				var ink := _FORM.INK if not hot else Color(0.75, 0.2, 0.1)
				_ART.fit(self, values[posmod(index + line, values.size())], Vector2(size.x * 0.5, y), px, size.x - 12.0, Color(ink, 1.0 - far * 0.45))
		for up: bool in [true, false]:
			var band := Rect2(2.0, 2.0 if up else size.y - cap, size.x - 4.0, cap - 2.0)
			var bright := on and _over.x >= 0.0 and band.has_point(_over)
			var green := (_FORM.GREEN if on else _FORM.GREY).lightened(0.2 if bright else 0.0)
			_ART.blob(self, band, bend * 0.9, green.lightened(0.35), green)
			var hub := band.get_center()
			var by := cap * 0.24 * (-1.0 if up else 1.0)
			draw_colored_polygon(PackedVector2Array([hub + Vector2(-absf(by) * 1.7, -by), hub + Vector2(absf(by) * 1.7, -by), hub + Vector2(0.0, by)]), Color.WHITE)


## The name the toon will wear, on a big white sign.
class Sign extends Control:
	var words := ""
	var tint := _FORM.BLUE

	func say(text: String) -> void:
		words = text
		queue_redraw()

	func _draw() -> void:
		_ART.shape(self, Rect2(1.5, 1.5, size.x - 3.0, size.y - 3.0), size.y * 0.24, Color.WHITE, _ART.PAPER, tint.darkened(0.2), maxf(size.y * 0.03, 2.0))
		var px := int(size.y * 0.42)
		if ToonGui.font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * 0.8)).x <= size.x * 0.92:
			_ART.write(self, words, size * 0.5, px, size.x * 0.92, _FORM.INK)
			return
		var lines := ToonGui.wrap_words(ToonGui.font(), words, px, size.x * 0.75).split("\n")
		if lines.size() < 2:
			_ART.write(self, words, size * 0.5, px, size.x * 0.92, _FORM.INK)
			return
		var rest := " ".join(lines.slice(1))
		_ART.write(self, lines[0], Vector2(size.x * 0.5, size.y * 0.31), px, size.x * 0.92, _FORM.INK)
		_ART.write(self, rest, Vector2(size.x * 0.5, size.y * 0.7), px, size.x * 0.92, _FORM.INK)


## Paper confetti for the finished toon.
class Confetti extends Control:
	var _bits: Array[Dictionary] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		var view := get_viewport_rect().size
		for index in 90:
			_bits.append({
				"at": Vector2(randf() * view.x, -randf() * view.y * 0.7),
				"fall": view.y * randf_range(0.35, 0.65),
				"sway": randf() * TAU,
				"tint": Color.from_hsv(randf(), 0.7, 1.0),
				"wide": view.y * randf_range(0.009, 0.018),
			})

	func _process(delta: float) -> void:
		for bit in _bits:
			bit["sway"] = float(bit["sway"]) + delta * 5.0
			bit["at"] = (bit["at"] as Vector2) + Vector2(sin(float(bit["sway"])) * 40.0, float(bit["fall"])) * delta
		queue_redraw()

	func _draw() -> void:
		for bit in _bits:
			var wide := float(bit["wide"])
			draw_set_transform(bit["at"], float(bit["sway"]), Vector2(1.0, absf(cos(float(bit["sway"]) * 1.3)) * 0.8 + 0.2))
			draw_rect(Rect2(-wide, -wide * 0.6, wide * 2.0, wide * 1.2), bit["tint"])
		draw_set_transform(Vector2.ZERO)
