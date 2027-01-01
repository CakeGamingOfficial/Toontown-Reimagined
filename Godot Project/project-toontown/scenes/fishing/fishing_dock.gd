extends Control

## The fishing screen's own part of the window: the dock along the bottom with the
## Jellybean Jar and the fish bucket on it, the bobber that casts, Help and Exit, and
## the clock. The session tells it what to show.

signal help
signal exit

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const _BINGO := preload("res://scenes/fishing/fish_bingo.gd")
## The bobber grows from the edge of the dock in Handheld Mode.
const _CAST_FOOT := -0.63
const _FISH_DYES: Array[String] = ["#ff7a3c", "#ff5a78", "#ffc525", "#4cc04c", "#b06ae0", "#38d0d6"]

static var _buckets := {}

var cast_button: Bobber
var help_button: Round
var exit_button: Round
var _jar: TextureRect
var _bucket: TextureRect
var _beans: Label
var _fish: Label
var _clock: Clock
var _pull: Pull


## The Cast button. It is a bobber, and it turns green while the line is pulled back.
class Bobber extends _FORM.Press:
	var held := false
	var power := 0.0

	func hold(on: bool, amount := 0.0) -> void:
		if held != on or not is_equal_approx(power, amount):
			held = on
			power = amount
			queue_redraw()

	func _draw() -> void:
		var hub := size * 0.5
		var wide := minf(size.x, size.y) * 0.5
		var dye := _FORM.GREEN if held else (_FORM.RED.lightened(0.18) if lit() else _FORM.RED)
		draw_circle(hub + Vector2(0.0, wide * 0.1), wide, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
		draw_circle(hub, wide * 0.98, _FORM.INK, true, -1.0, true)
		draw_circle(hub, wide * 0.87, Color.WHITE, true, -1.0, true)
		var dome := PackedVector2Array()
		for step: int in 25:
			dome.append(hub + Vector2.LEFT.rotated(PI * step / 24.0) * wide * 0.87)
		draw_colored_polygon(dome, dye)
		draw_circle(hub - Vector2(wide * 0.3, wide * 0.5), wide * 0.15, Color(1.0, 1.0, 1.0, 0.75), true, -1.0, true)
		var words := "%d%%" % roundi(power * 100.0) if held else "Cast"
		_ART.write(self, words, hub + Vector2(0.0, wide * 0.05), int(wide * 0.86), wide * 1.75, Color.WHITE, _FORM.INK, maxi(int(wide * 0.26), 3))


## Help and Exit, with their names under them.
class Round extends _FORM.Press:
	var mark := "?"

	func _draw() -> void:
		var wide := size.x * 0.5
		var hub := Vector2(wide, wide)
		_ART.medal(self, hub, wide * (0.86 if sunk() else 0.92), tint.lightened(0.25) if lit() else tint, null, 0.08)
		if mark == "x":
			var arm := wide * 0.3
			for layer: int in 2:
				var thick := wide * (0.36 if layer == 0 else 0.2)
				var dye := _FORM.INK if layer == 0 else Color.WHITE
				for way: float in [-1.0, 1.0]:
					draw_line(hub - Vector2(arm, arm * way), hub + Vector2(arm, arm * way), dye, thick, true)
					draw_circle(hub - Vector2(arm, arm * way), thick * 0.5, dye, true, -1.0, true)
					draw_circle(hub + Vector2(arm, arm * way), thick * 0.5, dye, true, -1.0, true)
		else:
			_ART.write(self, mark, hub, int(wide * 1.35), wide * 2.0, Color.WHITE, _FORM.INK, int(wide * 0.34))
		_ART.write(self, caption, Vector2(wide, size.y - wide * 0.22), int(wide * 0.62), wide * 2.4, Color.WHITE, _FORM.INK, maxi(int(wide * 0.2), 3))


## An alarm clock whose colored face empties as the time runs out.
class Clock extends Control:
	var left := 45
	var share := 1.0

	func tell(seconds: float, whole: float) -> void:
		var now := ceili(seconds)
		var part := clampf(seconds / whole, 0.0, 1.0)
		if now != left or absf(part - share) > 0.008:
			left = now
			share = part
			queue_redraw()

	func _draw() -> void:
		var late := left <= 10
		var hub := size * Vector2(0.5, 0.55)
		var wide := size.y * 0.4
		if late and left > 0:
			hub.x += wide * 0.05 * (1.0 if left % 2 == 0 else -1.0)
		for side: float in [-1.0, 1.0]:
			draw_line(hub + Vector2(side * wide * 0.55, wide * 0.7), hub + Vector2(side * wide * 0.8, wide * 1.08), _FORM.INK, wide * 0.24, true)
			var bell := hub + Vector2(side * wide * 0.66, -wide * 0.86)
			draw_circle(bell, wide * 0.36, _FORM.INK, true, -1.0, true)
			draw_circle(bell, wide * 0.28, _FORM.YELLOW, true, -1.0, true)
			draw_circle(bell - Vector2(0.0, wide * 0.08), wide * 0.14, _FORM.YELLOW.lightened(0.55), true, -1.0, true)
		draw_circle(hub, wide * 1.02, _FORM.INK, true, -1.0, true)
		draw_circle(hub, wide * 0.94, _FORM.RED if late else _FORM.BLUE, true, -1.0, true)
		draw_circle(hub, wide * 0.76, _ART.PAPER, true, -1.0, true)
		var dye := _FORM.RED if late else (_FORM.YELLOW if share < 0.5 else _FORM.GREEN)
		if share > 0.01:
			draw_arc(hub, wide * 0.65, -PI * 0.5, -PI * 0.5 + TAU * share, 48, dye, wide * 0.18, true)
		_ART.write(self, str(left), hub, int(wide * 0.86), wide * 1.1, _FORM.RED if late else _FORM.INK, Color.WHITE, int(wide * 0.16))


## The arrow over the water, and the band that stretches back while the line is pulled.
class Pull extends Control:
	var power := 0.0
	var stuck := false

	func aim(amount: float, angle: float, limit: bool) -> void:
		visible = true
		power = amount
		rotation = deg_to_rad(angle)
		stuck = limit
		queue_redraw()

	func _draw() -> void:
		# This control's own size is one unit: the bobber's width.
		var one := size.x
		var dye := _FORM.RED if stuck else _FORM.GREEN.lerp(_FORM.YELLOW, clampf(power * 2.0, 0.0, 1.0)).lerp(Color(1.0, 0.45, 0.1), clampf(power * 2.0 - 1.0, 0.0, 1.0))
		var band := Rect2(-one * 0.24, 0.0, one * 0.48, one * (0.55 + 1.35 * power))
		_ART.shape(self, band, one * 0.2, dye.lightened(0.35), dye, _FORM.INK, one * 0.06)
		var notch := 0.85
		while notch < 0.45 + 1.35 * power:
			draw_line(Vector2(-one * 0.13, one * notch), Vector2(one * 0.13, one * notch), Color(_FORM.INK, 0.45), one * 0.05, true)
			notch += 0.22
		var tip := PackedVector2Array([Vector2(0.0, -one * (1.05 + 0.25 * power)), Vector2(-one * 0.42, -one * 0.6), Vector2(one * 0.42, -one * 0.6)])
		draw_colored_polygon(tip, dye.lightened(0.2))
		tip.append(tip[0])
		tip.append(tip[1])
		draw_polyline(tip, _FORM.INK, one * 0.06, true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_jar = _picture("Jar")
	_beans = _number("Beans")
	_bucket = _picture("Bucket")
	_fish = _number("Fish")
	_clock = Clock.new()
	_clock.name = "Clock"
	_clock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clock)
	_pull = Pull.new()
	_pull.name = "Arrow"
	_pull.visible = false
	_pull.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pull)
	cast_button = Bobber.new()
	cast_button.name = "Cast"
	add_child(cast_button)
	help_button = _round("Help", "?", _FORM.BLUE)
	help_button.pressed.connect(func() -> void: help.emit())
	exit_button = _round("Exit", "x", _FORM.RED)
	exit_button.pressed.connect(func() -> void: exit.emit())


func _picture(called: String) -> TextureRect:
	var picture := TextureRect.new()
	picture.name = called
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(picture)
	return picture


func _number(called: String) -> Label:
	var label := Label.new()
	label.name = called
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _round(words: String, mark: String, tint: Color) -> Round:
	var button := Round.new(words, tint)
	button.name = words
	button.mark = mark
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(button)
	return button


func show_beans(count: int, most: int) -> void:
	_JAR.show(_jar, _beans, count, most)


func show_fish(count: int, most: int) -> void:
	_fish.text = "%d/%d" % [count, most]
	_bucket.texture = bucket(float(count) / maxi(most, 1))
	_JAR.seat_number(_fish, _bucket.get_rect())


func show_time(seconds: float, whole: float) -> void:
	_clock.tell(seconds, whole)


## `amount` below 0 puts the arrow away.
func aim(amount: float, angle := 0.0, stuck := false) -> void:
	cast_button.hold(true, maxf(amount, 0.0))
	if amount <= 0.0:
		_pull.visible = false
	else:
		_pull.aim(amount, angle, stuck)


func rest() -> void:
	cast_button.hold(false)
	_pull.visible = false


func arrange(view: Vector2) -> void:
	position = Vector2.ZERO
	size = view
	var big: float = _BINGO.dock_size(view)
	_put(_jar, view, big, -1.0, -0.745, -0.785, 0.42, 0.42)
	_put(_bucket, view, big, -1.0, 0.769, -0.785, 0.42, 0.42)
	_jar.position = _UI.moved("fish_jar", _jar.position, _jar.size, view)
	_bucket.position = _UI.moved("fish_bucket", _bucket.position, _bucket.size, view)
	_JAR.seat_number(_beans, _jar.get_rect())
	_JAR.seat_number(_fish, _bucket.get_rect())
	_put(cast_button, view, big, _CAST_FOOT, 0.0, -0.5, 0.19, 0.19)
	# In a squarer window the book covers this corner of the dock, so both sit above it.
	var lift := 0.42 if view.x / view.y < 1.55 else 0.0
	_put(exit_button, view, big, -1.0, 1.1725, -0.895 + lift, 0.17, 0.19)
	_put(help_button, view, big, -1.0, 1.1725, -0.69 + lift, 0.17, 0.19)
	var away := _UI.shift("fish_buttons", exit_button.get_rect().merge(help_button.get_rect()), view)
	exit_button.position += away
	help_button.position += away
	# A narrow window or Handheld Mode moves the clock clear of the friends button.
	var face := Vector2(0.36, 0.34) * maxf(_UI.size_up(), 1.0)
	ToonGui.place(_clock, view, minf(1.16, view.x / view.y - 0.38 - face.x * 0.5), 0.99 - face.y * 0.5, face.x, face.y)
	_clock.position = _UI.moved("fish_clock", _clock.position, _clock.size, view)
	_clock.queue_redraw()
	# A full pull has to stay in the window.
	_pull.size = Vector2.ONE * minf(cast_button.size.x, view.y * 0.115)
	_pull.pivot_offset = Vector2.ZERO
	_pull.position = cast_button.position + cast_button.size * 0.5
	queue_redraw()


## ToonGui.place, drawn `big` times larger away from the middle of the line at `foot`.
func _put(control: Control, view: Vector2, big: float, foot: float, x: float, z: float, w: float, h: float) -> void:
	ToonGui.place(control, view, x * big, foot + (z - foot) * big, w * big, h * big)
	control.queue_redraw()


func _draw() -> void:
	var half := size.y * 0.5
	var big: float = _BINGO.dock_size(size)
	var one := half * big
	var wide := minf(1.33 * one, size.x * 0.5 + one * 0.1)
	var top := size.y - 0.255 * one
	var middle := size.x * 0.5
	# Posts stand behind the boards, and rope hangs between them.
	for side: float in [-1.0, 1.0]:
		var post := Rect2(middle + side * wide * 0.955 - one * 0.045, top - one * 0.075, one * 0.09, one * 0.5)
		_ART.shape(self, post, one * 0.03, Color(0.98, 0.78, 0.5), Color(0.66, 0.42, 0.22), _FORM.INK, one * 0.011)
		draw_line(post.position + Vector2(one * 0.008, one * 0.035), post.position + Vector2(one * 0.082, one * 0.035), _FORM.RED, one * 0.02)
	var tall := one * 0.09
	for board: int in 3:
		var tint := [Color(0.86, 0.6, 0.34), Color(0.78, 0.52, 0.28), Color(0.7, 0.45, 0.24)][board] as Color
		var give := [0.0, 0.022, 0.008][board] as float
		var area := Rect2(middle - wide + give * one, top + board * tall, (wide - give * one) * 2.0, tall * 1.06)
		_ART.shape(self, area, one * 0.022, tint.lightened(0.28), tint, _FORM.INK, one * 0.011)
		for line: int in 7:
			var from := area.position + Vector2(area.size.x * fmod(0.05 + line * 0.147 + board * 0.06, 0.9), tall * (0.35 + 0.3 * (line % 2)))
			draw_line(from, from + Vector2(one * (0.12 + 0.05 * (line % 3)), 0.0), Color(tint.darkened(0.3), 0.55), one * 0.007, true)
		for side: float in [0.03, 0.97]:
			draw_circle(area.position + Vector2(area.size.x * side, tall * 0.5), one * 0.011, _FORM.INK, true, -1.0, true)


## A yellow pail. The fuller it is, the more fish look out of it.
static func bucket(full: float) -> Texture2D:
	var shown := ceili(clampf(full, 0.0, 1.0) * 6.0)
	if not _buckets.has(shown):
		var ink := "#291f4d"
		var words := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 200 200' width='320' height='320'><defs><linearGradient id='b' x1='0' y1='0' x2='1' y2='0'><stop offset='0' stop-color='#ffe667'/><stop offset='0.55' stop-color='#ffc81e'/><stop offset='1' stop-color='#e29a10'/></linearGradient></defs><g stroke='%s' stroke-width='6' stroke-linejoin='round'>" % ink
		words += "<ellipse cx='100' cy='62' rx='84' ry='20' fill='#c98a10'/><ellipse cx='100' cy='67' rx='72' ry='13' fill='#4ab8f0' stroke-width='3'/>"
		var seats := [Vector3(100, 40, 0), Vector3(62, 47, -20), Vector3(140, 47, 20), Vector3(82, 54, -8), Vector3(121, 55, 10), Vector3(45, 61, -28)]
		for index: int in shown:
			var seat: Vector3 = seats[index]
			words += "<g transform='translate(%d %d) rotate(%d)' stroke-width='4'><path d='M-15 34Q-22 -4 0 -22 22 -4 15 34Z' fill='%s'/><path d='M-13 8Q-24 10 -24 20L-13 20ZM13 8Q24 10 24 20L13 20Z' fill='%s'/><circle cx='-7' cy='-1' r='5' fill='#fff' stroke-width='2.5'/><circle cx='7' cy='-1' r='5' fill='#fff' stroke-width='2.5'/><circle cx='-6' cy='0' r='1.6' fill='%s' stroke='none'/><circle cx='6' cy='0' r='1.6' fill='%s' stroke='none'/><path d='M-5 11Q0 15 5 11' fill='none' stroke-width='2.5' stroke-linecap='round'/></g>" % [int(seat.x), int(seat.y), int(seat.z), _FISH_DYES[index], _FISH_DYES[index], ink, ink]
		words += "<path d='M16 62Q22 82 100 83 178 82 184 62L166 182Q164 192 150 192H50Q36 192 34 182Z' fill='url(#b)'/><path d='M22 96Q100 118 178 96L174 116Q100 136 26 116Z' fill='#ff9a2a' stroke-width='4'/><path d='M40 128L46 176' stroke='#fff' stroke-opacity='0.7' stroke-width='8' stroke-linecap='round'/></g>"
		words += _JAR.plate_svg() + "</svg>"
		var image := Image.new()
		if image.load_svg_from_string(words) != OK:
			return null
		image.fix_alpha_edges()
		image.generate_mipmaps()
		_buckets[shown] = ImageTexture.create_from_image(image)
	return _buckets[shown]
