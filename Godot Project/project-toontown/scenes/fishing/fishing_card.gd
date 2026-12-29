extends Control

## The card that pops up while fishing. The first time it shows how to cast in three moving
## pictures, with what bait costs and where better rods come from. It also says when the bucket is full or the jellybeans have run out.

signal closed

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _ROLL := preload("res://scenes/fishing/fish_roll.gd")
const _CAST := preload("res://assets/gui/fishing/castButton.png")
const _TIP := preload("res://assets/gui/fishing/arrowTip.png")
const _TAIL := preload("res://assets/gui/fishing/arrowTail.png")
const _JAR := preload("res://scenes/gui/bean_jar.gd")
const _CURSOR := preload("res://assets/gui/toon_cursor.png")
const _DOCK_BUCKET := preload("res://scenes/fishing/fishing_dock.gd")
const _STEPS: Array[String] = ["Hold the Cast button and drag down.", "Drag farther for a longer cast. Tilt to aim.", "Let go to land your bobber by the fish shadows."]
const _MORE := "Better rods catch more species! Buy one from Clarabelle's Cattlelog on the phone in your Estate house."
const _BEST := "You own the best rod there is! Try different ponds to find new species."
const _RODS: Array[Color] = [Color(0.72, 0.53, 0.34), Color(0.62, 0.78, 0.36), Color(0.80, 0.45, 0.25), Color(0.66, 0.74, 0.84), Color(1.0, 0.80, 0.22)]
const _TINTS: Array[Color] = [Color(0.93, 0.32, 0.28), Color(1.0, 0.68, 0.12), Color(0.22, 0.6, 0.96)]
## One run through all three pictures, in seconds.
const _LOOP := 6.0

var _heading := ""
var _words := ""
var _picture: Texture2D
var _button: _FORM.Push
var _rod := 0
var _px := 20.0
var _clock := 0.0


## The round ? button that brings the lesson back.
class Help extends _FORM.Press:
	func _draw() -> void:
		var hub := size * 0.5
		var wide := minf(size.x, size.y) * 0.45
		_ART.medal(self, hub, wide * (0.94 if sunk() else 1.0), _FORM.BLUE.lightened(0.25) if lit() else _FORM.BLUE)
		_ART.write(self, "?", hub - Vector2(0.0, wide * 0.02), int(wide * 1.45), wide * 2.0, Color.WHITE, _FORM.INK, int(wide * 0.36))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_button = _FORM.Push.new("", _FORM.YELLOW)
	_button.name = "OK"
	_button.pressed.connect(func() -> void: closed.emit())
	add_child(_button)


## `again` is for a click that let go without pulling.
func teach(rod: int, again: bool) -> void:
	_heading = "Almost! Keep Holding as You Drag" if again else "How to Fish"
	_words = ""
	_rod = clampi(rod, 0, 4)
	_picture = null
	_button.say("Try Again" if again else "Let's Fish!")
	_open()


func tell(heading: String, words: String, full: bool) -> void:
	_heading = heading
	_words = words
	_picture = _DOCK_BUCKET.bucket(1.0) if full else _JAR.art(0.0)
	_button.say("Exit")
	_open()


func _open() -> void:
	_clock = 0.0
	visible = true
	arrange(get_viewport_rect().size)


## In the middle, above the Cast button, and never wider or taller than the window.
func arrange(view: Vector2) -> void:
	var shape := Vector2(42.0, 27.2) if _picture == null else Vector2(29.0, 12.5)
	_px = minf(view.y * (0.0234 if _picture == null else 0.0262) * maxf(_UI.size_up(), 1.0), minf(view.x * 0.94 / shape.x, view.y * 0.86 / shape.y))
	size = shape * _px
	position = Vector2((view.x - size.x) * 0.5, clampf(view.y * (0.705 if _picture == null else 0.58) - size.y, view.y * 0.06, view.y * 0.98 - size.y))
	var wide := Vector2(11.0, 2.7) * _px
	_button.put(Rect2(Vector2((size.x - wide.x) * 0.5, size.y - wide.y - _px * 0.9), wide), int(_px * 1.4))
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _picture != null:
		return
	_clock = fmod(_clock + delta, _LOOP)
	queue_redraw()


func _draw() -> void:
	var mid := size.x * 0.5
	_ART.card(self, Rect2(Vector2.ZERO, size), _px * 1.3, _FORM.BLUE, _px * 0.34)
	_FORM.ribbon(self, _heading, Vector2(mid, _px * 0.1), int(_px * 1.75), _FORM.RED)
	if _picture != null:
		var side := _px * 6.0
		draw_texture_rect(_picture, Rect2(_px * 1.4, _px * 2.1, side, side), false)
		var room := size.x - side - _px * 4.0
		var lines := ToonGui.wrap_words(ToonGui.font(), _words, int(_px * 1.2), room).split("\n")
		var y := _px * 5.2 - (lines.size() - 1) * _px * 0.8
		for line: String in lines:
			_ART.write(self, line, Vector2(size.x - room * 0.5 - _px * 1.3, y), int(_px * 1.2), room, _FORM.INK)
			y += _px * 1.6
		return
	var gap := _px * 0.9
	var each := (size.x - _px * 2.4 - gap * 2.0) / 3.0
	var now := int(_clock / (_LOOP / 3.0))
	for step: int in 3:
		var pane := Rect2(_px * 1.2 + step * (each + gap), _px * 2.3, each, _px * 10.2)
		var tint := _TINTS[step]
		var live := step == now
		_ART.shape(self, pane, _px * 0.9, Color(0.30, 0.66, 0.93), Color(0.16, 0.45, 0.80), _FORM.YELLOW if live else tint.darkened(0.2), _px * (0.38 if live else 0.24))
		match step:
			0: _press_picture(pane)
			1: _aim_picture(pane)
			2: _land_picture(pane)
		var dot := pane.position + Vector2(_px * 0.5, _px * 0.5)
		draw_circle(dot, _px * 1.15, _FORM.INK, true, -1.0, true)
		draw_circle(dot, _px * 0.98, tint, true, -1.0, true)
		_ART.write(self, str(step + 1), dot, int(_px * 1.4), _px * 2.0, Color.WHITE, _FORM.INK, int(_px * 0.36))
		var lines := ToonGui.wrap_words(ToonGui.font(), _STEPS[step], int(_px * 1.08), each - _px * 0.4).split("\n")
		var y := pane.end.y + _px * 1.35
		for line: String in lines:
			_ART.write(self, line, Vector2(pane.get_center().x, y), int(_px * 1.08), each, _FORM.INK)
			y += _px * 1.35
	var half := (size.x - _px * 2.4 - gap) * 0.5
	_bait_box(Rect2(_px * 1.2, _px * 16.1, half, _px * 7.0))
	_rod_box(Rect2(_px * 1.2 + half + gap, _px * 16.1, half, _px * 7.0))


func _box(area: Rect2, heading: String, tint: Color) -> void:
	_ART.shape(self, area, _px * 0.8, Color.WHITE, tint.lightened(0.8), tint, _px * 0.2)
	_ART.write(self, heading, area.position + Vector2(area.size.x * 0.5, _px * 1.05), int(_px * 1.25), area.size.x - _px, tint.darkened(0.5))


## Every rod with the jellybeans one cast takes. The toon's own rod is marked.
func _bait_box(area: Rect2) -> void:
	var cost := _ROLL.cast_cost(_rod)
	_box(area, "Your %s Rod Uses %d Jellybean%s" % [_ROLL.rod_name(_rod), cost, "" if cost == 1 else "s"], _FORM.GREEN)
	_ART.write(self, "Each cast costs 1 jellybean per rod tier.", area.position + Vector2(area.size.x * 0.5, _px * 2.6), int(_px * 1.0), area.size.x - _px, _FORM.INK)
	var wide := (area.size.x - _px * 0.8) / _RODS.size()
	for rod: int in _RODS.size():
		var chip := Rect2(area.position + Vector2(_px * 0.4 + wide * rod, _px * 3.6), Vector2(wide, _px * 3.0)).grow_individual(-_px * 0.12, 0.0, -_px * 0.12, 0.0)
		var own := rod == _rod
		_ART.shape(self, chip, _px * 0.55, _RODS[rod].lightened(0.55), _RODS[rod], _FORM.RED if own else _FORM.INK, _px * (0.3 if own else 0.12))
		_ART.write(self, _ROLL.rod_name(rod), chip.position + Vector2(chip.size.x * 0.5, _px * 0.9), int(_px * 0.85), chip.size.x - _px * 0.4, _FORM.INK)
		_ART.write(self, str(_ROLL.cast_cost(rod)), chip.position + Vector2(chip.size.x * 0.34, _px * 2.1), int(_px * 1.2), chip.size.x * 0.5, Color.WHITE, _FORM.INK, int(_px * 0.34))
		_bean(chip.position + Vector2(chip.size.x * 0.66, _px * 2.05))


func _bean(at: Vector2) -> void:
	for layer: int in 2:
		var fat := _px * (0.12 if layer == 0 else 0.0)
		draw_set_transform(at, -0.45)
		var dye := _FORM.INK if layer == 0 else Color(1.0, 0.36, 0.55)
		_ART.blob(self, Rect2(-_px * 0.62, -_px * 0.38, _px * 1.24, _px * 0.76).grow(fat), _px * 0.38 + fat, dye, dye)
	_ART.blob(self, Rect2(-_px * 0.36, -_px * 0.25, _px * 0.6, _px * 0.18), _px * 0.09, Color(1.0, 1.0, 1.0, 0.75), Color(1.0, 1.0, 1.0, 0.75))
	draw_set_transform(Vector2.ZERO)


func _rod_box(area: Rect2) -> void:
	var best := _rod >= _RODS.size() - 1
	_box(area, "Top Rod!" if best else "Want More Kinds of Fish?", _FORM.BLUE)
	var lines := ToonGui.wrap_words(ToonGui.font(), _BEST if best else _MORE, int(_px * 1.08), area.size.x - _px * 1.2).split("\n")
	var y := area.position.y + _px * 4.3 - (lines.size() - 1) * _px * 0.7
	for line: String in lines:
		_ART.write(self, line, Vector2(area.get_center().x, y), int(_px * 1.08), area.size.x - _px, _FORM.INK)
		y += _px * 1.4


## How far through its own turn a picture is. Each rests on its last frame until the loop ends.
func _turn(step: int) -> float:
	return clampf(_clock / (_LOOP / 3.0) - step, 0.0, 1.0)


func _press_picture(pane: Rect2) -> void:
	var pull := smoothstep(0.35, 0.95, _turn(0))
	var held := _turn(0) > 0.2
	var button := Vector2(pane.get_center().x, pane.position.y + _px * 2.7)
	_arrow(button, pull * 0.75, 0.0)
	_cast_button(button, held)
	_pointer(button + Vector2(_px * 0.1, _px * (0.2 + pull * 3.9)), held)


func _aim_picture(pane: Rect2) -> void:
	var turn := _turn(1)
	var pull := lerpf(0.4, 1.0, smoothstep(0.0, 0.45, turn))
	var lean := sin(smoothstep(0.4, 1.0, turn) * TAU) * 0.5
	var button := Vector2(pane.get_center().x, pane.position.y + _px * 2.7)
	_arrow(button, pull, lean)
	_cast_button(button, true)
	_pointer(button + Vector2(0.0, _px * (0.8 + pull * 3.9)).rotated(lean), true)


func _land_picture(pane: Rect2) -> void:
	var turn := _turn(2)
	var pool := pane.get_center() + Vector2(_px * 2.2, _px * 1.4)
	draw_set_transform(pool, 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, _px * 2.7, Color.WHITE, true, -1.0, true)
	draw_circle(Vector2.ZERO, _px * 2.45, Color(0.05, 0.2, 0.42), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	var swim := _clock * 1.6
	for fish: int in 3:
		var at := swim + fish * TAU / 3.0
		_fish(pool + Vector2(cos(at) * 1.5, sin(at) * 0.85) * _px, Vector2(-sin(at), cos(at) * 0.6).angle(), [Color(1.0, 0.5, 0.15), Color(1.0, 0.8, 0.2), Color(1.0, 0.45, 0.55)][fish])
	var from := Vector2(pane.position.x + _px * 1.2, pane.end.y - _px * 1.0)
	var flown := smoothstep(0.1, 0.6, turn)
	var bob := from.lerp(pool, flown) - Vector2(0.0, sin(flown * PI) * _px * 4.6)
	if flown >= 1.0:
		var ring := fmod((turn - 0.6) * 2.5, 1.0)
		draw_set_transform(pool, 0.0, Vector2(1.0, 0.62))
		draw_arc(Vector2.ZERO, _px * (0.6 + ring * 2.2), 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 1.0 - ring), _px * 0.18, true)
		draw_set_transform(Vector2.ZERO)
	var line := PackedVector2Array()
	for point: int in 13:
		var along := point / 12.0
		line.append(from.lerp(bob, along) - Vector2(0.0, sin(along * PI) * _px * 1.2))
	draw_polyline(line, Color(1.0, 1.0, 1.0, 0.9), maxf(_px * 0.12, 1.2), true)
	draw_circle(bob, _px * 0.62, _FORM.INK, true, -1.0, true)
	draw_circle(bob, _px * 0.5, Color.WHITE, true, -1.0, true)
	draw_circle(bob - Vector2(0.0, _px * 0.12), _px * 0.36, _FORM.RED, true, -1.0, true)


func _cast_button(at: Vector2, held: bool) -> void:
	var side := _px * 2.5
	draw_texture_rect(_CAST, Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, Color(0.2, 1.0, 0.2) if held else Color(1.0, 0.15, 0.1))


## The same arrow that grows out of the real button.
func _arrow(at: Vector2, pull: float, lean: float) -> void:
	if pull <= 0.02:
		return
	var tint := Color(1.0, 1.0 - pow(pull, 3.0) * 0.8, 0.1, 0.95)
	draw_set_transform(at, lean)
	draw_texture_rect(_TIP, Rect2(-_px * 1.5, -_px * 2.2, _px * 3.0, _px * 1.3), false, tint)
	draw_texture_rect(_TAIL, Rect2(-_px * 1.1, _px * 1.0, _px * 2.2, _px * 3.9 * pull), false, tint)
	draw_set_transform(Vector2.ZERO)


## The game's own pointer, with its tip at `at`. It sinks a little while it is pressing.
func _pointer(at: Vector2, held: bool) -> void:
	var by := _px * (2.6 if held else 2.9)
	draw_texture_rect(_CURSOR, Rect2(at, Vector2(by * _CURSOR.get_width() / _CURSOR.get_height(), by)), false)


func _fish(at: Vector2, turn: float, dye: Color) -> void:
	draw_set_transform(at, turn, Vector2.ONE * _px)
	draw_colored_polygon(PackedVector2Array([Vector2(-0.35, 0.0), Vector2(-0.85, -0.32), Vector2(-0.85, 0.32)]), dye)
	draw_set_transform(at, turn, Vector2(_px, _px * 0.5))
	draw_circle(Vector2.ZERO, 0.58, dye, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
