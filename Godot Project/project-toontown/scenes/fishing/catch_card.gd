extends Control

## What came up on the line: a fish swimming in its own window with its weight and
## worth, a boot, some jellybeans, or nothing at all. An item for a ToonTask gets a line of its own.

signal closed

const _ART := preload("res://scenes/shticker/card_art.gd")
const _FORM := preload("res://scenes/shticker/toon_form.gd")
const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _PHOTO := preload("res://scenes/fishing/fish_photo.gd")
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _BOOT := "<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 100 100' width='256' height='256'><g stroke='#291f4d' stroke-width='4.500' stroke-linejoin='round' stroke-linecap='round'><path d='M34 14L70 9 66 47Q92 52 93 74V82H20Q17 62 30 48Z' fill='#9a7a3c'/><path d='M18 80H95V90H60L56 85H46L44 90H18Z' fill='#5d4526'/><path d='M33 13Q50 22 70 9L71 20Q52 30 32 25Z' fill='#c9a45a'/><path d='M52 34L68 38M50 45L66 49M50 56L70 58' stroke='#fff6d0' stroke-width='3.500' fill='none'/><path d='M27 62Q30 55 36 52' stroke='#fff' stroke-opacity='0.600' fill='none'/><circle cx='82' cy='66' r='4' fill='#5d4526' stroke-width='2.500'/></g></svg>"

static var _boot: Texture2D

var _heading := ""
var _name := ""
var _weight := ""
var _beans := 0
var _experience := 0
## What came up for a ToonTask.
var _item := ""
var _tint := _FORM.BLUE
## fish, boot, beans, item or none.
var _kind := "none"
var _star := false
var _px := 20.0
var _age := 0.0
var _photo: _PHOTO
var _button: _FORM.Push


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	add_to_group("catch_card")
	_photo = _PHOTO.new()
	_photo.name = "FishPhoto"
	add_child(_photo)
	_photo.tint_water(Color(0.42, 0.78, 0.98))
	_button = _FORM.Push.new("Keep Fishing", _FORM.YELLOW)
	_button.name = "Close"
	_button.pressed.connect(func() -> void: closed.emit())
	add_child(_button)


## `news` is "New Species!", "New Record!" or empty.
func show_fish(genus: int, fish_name: String, weight: String, beans: int, news: String) -> void:
	_kind = "fish"
	_star = not news.is_empty()
	_heading = news if _star else "You Caught a Fish!"
	_tint = _FORM.GREEN if _star else _FORM.BLUE
	_name = fish_name
	_weight = weight
	_beans = beans
	_open()
	_photo.show_genus(genus)


func show_boot() -> void:
	_kind = "boot"
	_heading = "You Caught..."
	_name = "An Old Boot!"
	_tint = Color(0.72, 0.5, 0.28)
	_open()


func show_beans(beans: int) -> void:
	_kind = "beans"
	_heading = "Lucky Catch!"
	_name = "%d jellybeans!" % beans
	_tint = Color(0.98, 0.45, 0.65)
	_open()


func show_words(heading: String, words: String) -> void:
	_kind = "none"
	_heading = heading
	_name = words
	_tint = _FORM.BLUE
	_open()


## ToonTask items that came up with the fish. Call this right after show_fish.
func show_item(names: PackedStringArray) -> void:
	_item = " and ".join(names)
	arrange(get_viewport_rect().size)


func show_item_only(names: PackedStringArray) -> void:
	_kind = "item"
	_heading = "You Caught..."
	_name = " and ".join(names) + "!"
	_tint = _FORM.GREEN
	_open()


## Call this right after one of the others.
func show_experience(points: int) -> void:
	_experience = points
	queue_redraw()


func put_away() -> void:
	visible = false
	_photo.clear()


func _open() -> void:
	_photo.clear()
	_age = 0.0
	_experience = 0
	_item = ""
	visible = true
	arrange(get_viewport_rect().size)


## In the middle, and always above the Cast button, which can throw again from there.
func arrange(view: Vector2) -> void:
	var shape := {"fish": Vector2(22.0, 25.6), "none": Vector2(22.0, 9.6)}.get(_kind, Vector2(19.0, 17.6)) as Vector2
	if _item != "":
		shape.y += 4.9
	_px = minf(view.y * 0.0186 * maxf(_UI.size_up(), 1.0), minf(view.x * 0.94 / shape.x, view.y * 0.62 / shape.y))
	size = shape * _px
	position = Vector2((view.x - size.x) * 0.5, clampf(view.y * 0.38 - size.y * 0.5, view.y * 0.05, view.y * 0.69 - size.y))
	pivot_offset = size * 0.5
	_photo.position = Vector2(_px * 1.75, _px * 2.65)
	_photo.size = Vector2(size.x - _px * 3.5, _px * 11.5)
	var wide := Vector2(11.5, 2.7) * _px
	_button.put(Rect2(Vector2((size.x - wide.x) * 0.5, size.y - wide.y - _px * 0.9), wide), int(_px * 1.4))
	queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	# It pops in, with a small bounce.
	var grow := minf(_age / 0.28, 1.0)
	scale = Vector2.ONE * (1.0 + sin(grow * PI) * 0.07 - (1.0 - grow) * 0.35)
	if _star:
		queue_redraw()


func _draw() -> void:
	var mid := size.x * 0.5
	if _star and _kind == "fish":
		_rays(Vector2(mid, size.y * 0.42))
	_ART.card(self, Rect2(Vector2.ZERO, size), _px * 1.3, _tint, _px * 0.4)
	_FORM.ribbon(self, _heading, Vector2(mid, _px * 0.15), int(_px * 1.75), _FORM.RED if not _star or _kind != "fish" else Color(1.0, 0.62, 0.1))
	if _experience > 0:
		var tag := Rect2(size.x - _px * 4.6, size.y - _px * 0.8, _px * 5.6, _px * 2.2)
		_ART.shape(self, tag, _px * 1.1, Color(0.62, 0.9, 1.0), Color(0.3, 0.68, 0.98), _FORM.INK, _px * 0.18)
		_ART.write(self, "+%d XP" % _experience, tag.get_center(), int(_px * 1.25), tag.size.x, Color.WHITE, _FORM.INK, int(_px * 0.35))
	match _kind:
		"fish":
			_ART.shape(self, _photo.get_rect().grow(_px * 0.32), _px * 0.5, _tint.lightened(0.2), _tint.darkened(0.15), _FORM.INK, _px * 0.16)
			_ART.write(self, _name, Vector2(mid, _px * 16.0), int(_px * 1.7), size.x - _px * 2.0, _FORM.INK)
			var each := (size.x - _px * 3.6) * 0.5
			for side: int in 2:
				var pill := Rect2(_px * 1.4 + side * (each + _px * 0.8), _px * 17.7, each, _px * 3.2)
				var dye := _FORM.BLUE if side == 0 else _FORM.YELLOW
				_ART.shape(self, pill, _px * 0.9, Color.WHITE, dye.lightened(0.65), dye, _px * 0.2)
				if side == 0:
					_ART.write(self, _weight, pill.get_center(), int(_px * 1.25), each - _px, _FORM.INK)
				else:
					_bean(pill.position + Vector2(_px * 1.8, pill.size.y * 0.5), _px * 0.85)
					_ART.write(self, str(_beans), pill.get_center() + Vector2(_px * 1.1, 0.0), int(_px * 1.8), each - _px * 3.2, Color.WHITE, _FORM.INK, int(_px * 0.42))
			if _item != "":
				var band := Rect2(_px * 1.4, _px * 21.7, size.x - _px * 2.8, _px * 4.1)
				_ART.shape(self, band, _px * 0.9, Color.WHITE, _FORM.GREEN.lightened(0.65), _FORM.GREEN, _px * 0.2)
				draw_texture_rect(_ICONS.PACKAGE, Rect2(band.position + Vector2(_px * 0.5, _px * 0.3), Vector2.ONE * _px * 3.5), false)
				var middle := band.get_center().x + _px * 1.9
				_ART.write(self, "ToonTask Item!", Vector2(middle, band.position.y + _px * 1.2), int(_px * 1.1), band.size.x - _px * 5.0, _FORM.GREEN.darkened(0.45))
				_ART.write(self, _item, Vector2(middle, band.position.y + _px * 2.8), int(_px * 1.45), band.size.x - _px * 5.0, _FORM.INK)
		"item":
			var wide := _px * 8.0
			draw_texture_rect(_ICONS.PACKAGE, Rect2(mid - wide * 0.5, _px * 2.4, wide, wide), false)
			_ART.write(self, _name, Vector2(mid, _px * 11.9), int(_px * 1.7), size.x - _px * 2.0, _FORM.INK)
		"boot":
			if _boot == null:
				var image := Image.new()
				if image.load_svg_from_string(_BOOT) == OK:
					_boot = ImageTexture.create_from_image(image)
			var side := _px * 8.6
			if _boot != null:
				draw_texture_rect(_boot, Rect2(mid - side * 0.5, _px * 2.0, side, side), false)
			_ART.write(self, _name, Vector2(mid, _px * 11.9), int(_px * 1.7), size.x - _px * 2.0, _FORM.INK)
		"beans":
			for spot: Vector3 in [Vector3(-3.4, 5.4, 1.7), Vector3(3.3, 5.0, 1.6), Vector3(0.0, 7.2, 2.3)]:
				_bean(Vector2(mid + spot.x * _px, spot.y * _px), spot.z * _px)
			_ART.write(self, _name, Vector2(mid, _px * 11.9), int(_px * 1.7), size.x - _px * 2.0, _FORM.INK)
		_:
			var lines := ToonGui.wrap_words(ToonGui.font(), _name, int(_px * 1.3), size.x - _px * 2.4).split("\n")
			var y := _px * 3.8 - (lines.size() - 1) * _px * 0.8
			for line: String in lines:
				_ART.write(self, line, Vector2(mid, y), int(_px * 1.3), size.x - _px * 2.0, _FORM.INK)
				y += _px * 1.6


## Light turns slowly behind something new.
func _rays(hub: Vector2) -> void:
	for ray: int in 14:
		var turn := _age * 0.35 + TAU * ray / 14.0
		draw_colored_polygon(PackedVector2Array([hub, hub + Vector2.RIGHT.rotated(turn - 0.11) * _px * 18.0, hub + Vector2.RIGHT.rotated(turn + 0.11) * _px * 18.0]), Color(1.0, 0.93, 0.4, 0.5))


func _bean(at: Vector2, wide: float) -> void:
	for layer: int in 2:
		var fat := wide * (0.18 if layer == 0 else 0.0)
		draw_set_transform(at, -0.45)
		var dye := _FORM.INK if layer == 0 else Color(1.0, 0.36, 0.55)
		_ART.blob(self, Rect2(-wide, -wide * 0.6, wide * 2.0, wide * 1.2).grow(fat), wide * 0.6 + fat, dye, dye)
	var shine := Color(1.0, 1.0, 1.0, 0.75)
	_ART.blob(self, Rect2(-wide * 0.6, -wide * 0.4, wide, wide * 0.28), wide * 0.14, shine, shine)
	draw_set_transform(Vector2.ZERO)
