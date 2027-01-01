class_name LaffMeter
extends Control

## LaffMeter.py drawn with the original laff_o_meter cards. Full Laff smiles.
## Anything less opens the mouth and drops teeth from the right. Empty Laff
## turns the head green and sad.
##
## The meter in the corner of the screen is a gold medal around that face. A gauge runs
## around the rim and the Laff is written on a ribbon, so the eyes are free to look about.
## Every other meter, such as the ones in a battle, stays plain.
##
## The cards keep the vertex rectangles from laff_o_meter.egg. Each number is
## centered on its eye, and the meter sits 19.6 pixels in from the corner.

const _HEADS := {
	"d": preload("res://assets/gui/tutorial/laff/doghead.png"),
	"c": preload("res://assets/gui/tutorial/laff/cathead.png"),
	"h": preload("res://assets/gui/tutorial/laff/horsehead.png"),
	"m": preload("res://assets/gui/tutorial/laff/mousehead.png"),
	"r": preload("res://assets/gui/tutorial/laff/bunnyhead.png"),
	"f": preload("res://assets/gui/tutorial/laff/duckhead.png"),
	"p": preload("res://assets/gui/tutorial/laff/monkeyhead.png"),
	"b": preload("res://assets/gui/tutorial/laff/bearhead.png"),
	"s": preload("res://assets/gui/tutorial/laff/pighead.png"),
	"w": preload("res://assets/gui/tutorial/laff/sheephead.png"),
	"g": preload("res://assets/gui/tutorial/laff/froghead.png"),
}
const _SMILE := preload("res://assets/gui/tutorial/laff/smile.png")
const _FROWN := preload("res://assets/gui/tutorial/laff/frown.png")
const _OPEN := preload("res://assets/gui/tutorial/laff/open_smile.png")
const _EYES := preload("res://assets/gui/tutorial/laff/eyes.png")
const _TEETH: Array[Texture2D] = [
	preload("res://assets/gui/tutorial/laff/tooth_6.png"),
	preload("res://assets/gui/tutorial/laff/tooth_5.png"),
	preload("res://assets/gui/tutorial/laff/tooth_4.png"),
	preload("res://assets/gui/tutorial/laff/tooth_3.png"),
	preload("res://assets/gui/tutorial/laff/tooth_2.png"),
	preload("res://assets/gui/tutorial/laff/tooth_1.png"),
]
const _FRACTIONS: Array[float] = [0.0, 0.166666, 0.333333, 0.5, 0.666666, 0.833333]
const _SAD := Color(0.58039216, 0.80392157, 0.34117647)
## min x, min z, max x, max z. Dog, cat, horse, mouse, rabbit, and duck share
## one card. Monkey, bear, pig, sheep, and frog share the wider card.
const _SQUARE_HEAD := Vector4(-1.71498, -1.71498, 1.5, 1.5)
const _WIDE_HEAD := Vector4(-2.02808, -1.82995, 2.04846, 1.73695)
const _MOUTH := Vector4(-1.5, -1.5, 1.5, 1.5)
const _EYE_CARD := Vector4(-1.04104, -0.293395, 1.04104, 0.693395)
const _TOOTH_BOUNDS: Array[Vector4] = [
	Vector4(-1.36317, -0.712279, -0.656499, 0.06826),
	Vector4(-1.21054, -1.04491, -0.347075, -0.184814),
	Vector4(-0.864194, -1.31928, -0.025596, -0.289792),
	Vector4(-0.034041, -1.28894, 0.616662, -0.32829),
	Vector4(0.212533, -1.14669, 1.076, -0.286587),
	Vector4(0.62354, -0.814828, 1.33021, -0.034288),
]
## Centers of the two white eyes in laff_o_meter, in the head's model space.
const _HP_EYE := Vector2(-0.4065, 0.203)
const _MAX_EYE := Vector2(0.4483, 0.203)
const _TEXT_SCALE := 0.48
## Impress BT digits are this fraction of the font size above the baseline.
const _INK_ABOVE := 0.34
## Half of the previous 19.6-pixel corner gap.
const _SCREEN_MARGIN := 9.8
const _ART := preload("res://scenes/shticker/card_art.gd")
const _MEDAL_SIZE := 1.22
## The gauge starts at the lower left and ends at the lower right. The ribbon sits between.
const _FROM := PI * 0.74
const _SWEEP := PI * 1.52
const _LOW := 0.25
## The eyes and the rays only drift, so they do not need every frame.
const _DRIFT := 0.05

var _head: TextureRect
var _face: TextureRect
var _eyes: Control
var _whites: TextureRect
var _hp_label: Label
var _max_label: Label
var _teeth: Array[TextureRect] = []
var _fur := Color.WHITE
var _head_card := _SQUARE_HEAD
var _hp := 15
var _max_hp := 15
var _followed: ToonLoadout
var _boing: Tween
var _boing_ready := false
var _medal := false
var _back: Control
var _front: Control
## Where the face is drawn. On the medal it is smaller than the meter.
var _face_area := Rect2()
var _trail := 0.0
var _clock := 0.0
## Seconds until the eyes and the rays move again.
var _still := 0.0


func setup(style: ToonStyle) -> void:
	for child in get_children():
		child.free()
	_teeth.clear()
	_back = null
	_front = null
	# The medal went with the children. It is put back on at the end.
	var worn := _medal
	_medal = false
	mouse_filter = MOUSE_FILTER_IGNORE
	var species := "d"
	_fur = Color(0.996, 0.695, 0.512)
	if style:
		species = style.species()
		_fur = style.painted_color("head")
	_head_card = _WIDE_HEAD if species in ["p", "b", "s", "w", "g"] else _SQUARE_HEAD
	_head = _card(_HEADS.get(species, _HEADS["d"]))
	_face = _card(_SMILE)
	_eyes = Control.new()
	_eyes.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_eyes)
	_whites = _card(_EYES)
	_whites.reparent(_eyes)
	_hp_label = _number()
	_max_label = _number()
	_eyes.add_child(_hp_label)
	_eyes.add_child(_max_label)
	for texture in _TEETH:
		var tooth := _card(texture)
		_teeth.append(tooth)
	if worn:
		_make_medal()
	_apply_size(108)
	set_hp(_hp, _max_hp)


## LaffMeter.start listens to the toon's hpChange. The eyes show that Laff.
func follow(the_loadout: ToonLoadout) -> void:
	if _followed != null and _followed.hp_changed.is_connected(_on_laff):
		_followed.hp_changed.disconnect(_on_laff)
	_followed = the_loadout
	if the_loadout == null:
		return
	the_loadout.hp_changed.connect(_on_laff)
	set_hp(the_loadout.hp, the_loadout.max_hp)


func loadout() -> ToonLoadout:
	return _followed


func _on_laff(current: int, maximum: int) -> void:
	set_hp(current, maximum)


func set_hp(current: int, maximum: int, quietly := false) -> void:
	var before := _hp
	_max_hp = maxi(maximum, 1)
	_hp = clampi(current, 0, _max_hp)
	var sad := _hp < 1
	var full := _hp >= _max_hp
	_head.modulate = _SAD if sad else _fur
	_eyes.visible = not sad
	_trail = maxf(_trail, float(before) / _max_hp)
	_repaint()
	if sad:
		_face.texture = _FROWN
	elif full:
		_face.texture = _SMILE
	else:
		_face.texture = _OPEN
	for index in _teeth.size():
		_teeth[index].visible = not sad and not full and float(_hp) > float(_max_hp) * _FRACTIONS[index]
	_hp_label.text = str(_hp)
	_max_label.text = str(_max_hp)
	if _boing_ready and not quietly and _hp != before:
		pulse(_hp > before)
	_boing_ready = true


## LaffMeter.animatedEffect. Gaining Laff pulses larger, losing it pulses smaller.
func pulse(larger: bool) -> void:
	if not is_inside_tree():
		return
	if _boing != null and _boing.is_valid():
		_boing.kill()
	pivot_offset = size * 0.5
	scale = Vector2.ONE
	var peak := 1.333 if larger else 0.667
	_boing = create_tween()
	_boing.tween_property(self, "scale", Vector2(peak, peak), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_boing.tween_property(self, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


static func corner(view: Vector2, pixels: float) -> Vector2:
	return Vector2(pixels * 0.5 + _SCREEN_MARGIN, view.y - pixels * 0.5 - _SCREEN_MARGIN)


## LocalToon puts the meter on the bottom left. Dock again when the window changes.
func dock(view: Vector2) -> void:
	if view.y < 2.0:
		return
	var pixels := docked_height(view)
	if not _medal:
		_make_medal()
	pixels *= _MEDAL_SIZE
	place(corner(view, pixels), pixels)
	position = preload("res://scenes/shticker/ui_settings.gd").moved("laff", position, size * scale, view)


## The gold medal look, for meters outside the corner.
func wear_medal() -> void:
	if not _medal:
		_make_medal()


func _make_medal() -> void:
	_medal = true
	_back = Control.new()
	_back.name = "Medal"
	_back.mouse_filter = MOUSE_FILTER_IGNORE
	_back.draw.connect(_draw_back)
	add_child(_back)
	move_child(_back, 0)
	_front = Control.new()
	_front.name = "Ribbon"
	_front.mouse_filter = MOUSE_FILTER_IGNORE
	_front.draw.connect(_draw_front)
	add_child(_front)
	_hp_label.visible = false
	_max_label.visible = false


func _repaint() -> void:
	if _back != null:
		_back.queue_redraw()
		_front.queue_redraw()


func _process(delta: float) -> void:
	if not _medal or not is_visible_in_tree():
		return
	_clock += delta
	var ratio := float(_hp) / _max_hp
	if _trail > ratio:
		_trail = maxf(_trail - delta * 0.35, ratio)
	else:
		_trail = ratio
		_still -= delta
		if _still > 0.0:
			return
	_still = _DRIFT
	_repaint()


func _gauge_color(ratio: float) -> Color:
	if ratio > 0.5:
		return Color(1.0, 0.85, 0.1).lerp(Color(0.25, 0.9, 0.25), (ratio - 0.5) * 2.0)
	return Color(0.95, 0.15, 0.12).lerp(Color(1.0, 0.85, 0.1), ratio * 2.0)


func _draw_back() -> void:
	var hub := Vector2(size.x * 0.5, size.y * 0.47)
	var rim := size.y * 0.46
	var ratio := float(_hp) / _max_hp
	var worry := 0.5 + 0.5 * sin(_clock * 7.0) if ratio <= _LOW else 0.0
	_back.draw_circle(hub + Vector2(rim * 0.04, rim * 0.08), rim * 1.02, Color(0.0, 0.0, 0.0, 0.3), true, -1.0, true)
	_back.draw_circle(hub, rim, _ART.GOLD.darkened(0.25), true, -1.0, true)
	_back.draw_circle(hub - Vector2(0.0, rim * 0.03), rim * 0.96, _ART.GOLD.lightened(0.3), true, -1.0, true)
	_back.draw_circle(hub, rim * 0.92, _ART.INK, true, -1.0, true)
	# The gauge, with what was just lost still showing for a moment.
	var way := rim * 0.82
	var thick := rim * 0.15
	_back.draw_arc(hub, way, _FROM, _FROM + _SWEEP, 56, Color(0.4, 0.38, 0.5), thick, true)
	if _trail > ratio:
		_back.draw_arc(hub, way, _FROM, _FROM + _SWEEP * _trail, 56, Color(1.0, 0.95, 0.8), thick, true)
	if ratio > 0.0:
		var color := _gauge_color(ratio).lerp(Color.WHITE, worry * 0.45)
		_back.draw_arc(hub, way, _FROM, _FROM + _SWEEP * ratio, 56, color, thick, true)
		_back.draw_arc(hub, way + thick * 0.22, _FROM, _FROM + _SWEEP * ratio, 56, Color(1.0, 1.0, 1.0, 0.4), thick * 0.22, true)
	for mark: int in range(1, 6):
		var at := Vector2.from_angle(_FROM + _SWEEP * mark / 6.0)
		_back.draw_line(hub + at * (way - thick * 0.5), hub + at * (way + thick * 0.5), Color(_ART.INK, 0.6), rim * 0.025, true)
	# A lighter pool of the toon's own color behind the head.
	var pool := _fur.lerp(Color(0.55, 0.8, 1.0), 0.6).lerp(Color(1.0, 0.35, 0.3), worry * 0.6)
	_back.draw_circle(hub, rim * 0.71, pool.darkened(0.25), true, -1.0, true)
	_back.draw_circle(hub - Vector2(0.0, rim * 0.05), rim * 0.64, pool.lightened(0.25), true, -1.0, true)
	for ray: int in 10:
		var turn := ray * TAU / 10.0 + _clock * 0.12
		_back.draw_colored_polygon(PackedVector2Array([hub, hub + Vector2.from_angle(turn) * rim * 0.59, hub + Vector2.from_angle(turn + 0.3) * rim * 0.59]), Color(1.0, 1.0, 1.0, 0.16))


func _draw_front() -> void:
	if _hp > 0:
		_draw_eyes()
	var tall := size.y * 0.2
	var band := Rect2(size.x * 0.08, size.y - tall * 1.02, size.x * 0.84, tall)
	var tint := _gauge_color(float(_hp) / _max_hp).darkened(0.1)
	_ART.blob(_front, band.grow(size.y * 0.018), tall * 0.6, _ART.INK, _ART.INK)
	_ART.blob(_front, band, tall * 0.5, Color.WHITE, _ART.PAPER.lerp(tint, 0.35))
	_ART.write(_front, "%d/%d" % [_hp, _max_hp], band.get_center(), int(tall * 0.86), band.size.x * 0.88, _ART.INK, Color.WHITE, maxi(int(tall * 0.14), 1))


## The pupils drift about, and the eyes shut for a blink now and then.
func _draw_eyes() -> void:
	var unit := _face_area.size.y / (_head_card.w - _head_card.y)
	var blink := fmod(_clock, 4.3) > 4.16
	var drift := Vector2(sin(_clock * 0.7) + 0.4 * sin(_clock * 1.9), 0.5 * sin(_clock * 1.1)) * unit * 0.07
	for eye: Vector2 in [_HP_EYE, _MAX_EYE]:
		var at := _map_point(eye.x, eye.y)
		if blink:
			_front.draw_circle(at, unit * 0.4, _fur, true, -1.0, true)
			_front.draw_line(at - Vector2(unit * 0.3, 0.0), at + Vector2(unit * 0.3, 0.0), Color.BLACK, unit * 0.09, true)
			continue
		# The whites are close together, so the pupils sit in toward the nose.
		var pupil := at + drift + Vector2(-signf(eye.x) * unit * 0.06, unit * 0.04)
		_front.draw_circle(pupil, unit * 0.2, Color.BLACK, true, -1.0, true)
		_front.draw_circle(pupil + Vector2(-0.06, -0.08) * unit, unit * 0.07, Color.WHITE, true, -1.0, true)


func screen_rect() -> Rect2:
	return Rect2(position, size * scale) if visible else Rect2()


## How much of the bottom of the view the docked meter takes, with its margin.
static func docked_reach(view: Vector2) -> float:
	return docked_height(view) * _MEDAL_SIZE + _SCREEN_MARGIN


static func docked_height(view: Vector2) -> float:
	return view.y * 0.15 * preload("res://scenes/shticker/ui_settings.gd").size_up()


func place(center: Vector2, pixels: float) -> void:
	_apply_size(pixels)
	position = center - size * 0.5


func _apply_size(pixels: float) -> void:
	# Size cannot drop below custom_minimum_size, so clear the floor first.
	var head_w := _head_card.z - _head_card.x
	var head_h := _head_card.w - _head_card.y
	custom_minimum_size = Vector2.ZERO
	size = Vector2(pixels * head_w / head_h, pixels)
	_face_area = Rect2(Vector2.ZERO, size)
	if _medal:
		size = Vector2(pixels, pixels)
		var head := Vector2(head_w / head_h, 1.0) * pixels * 0.56
		_face_area = Rect2(Vector2(pixels * 0.5, pixels * 0.455) - head * 0.5, head)
		_back.size = size
		_front.size = size
		_repaint()
	custom_minimum_size = size
	pivot_offset = size * 0.5
	_place_card(_head, _head_card)
	_place_card(_face, _MOUTH)
	_eyes.position = Vector2.ZERO
	_eyes.size = size
	_place_card(_whites, _EYE_CARD)
	_place_number(_hp_label, _HP_EYE)
	_place_number(_max_label, _MAX_EYE)
	for index in mini(_teeth.size(), _TOOTH_BOUNDS.size()):
		var tooth := _teeth[index]
		if not is_instance_valid(tooth):
			continue
		_place_card(tooth, _TOOTH_BOUNDS[index])


func _place_card(card: TextureRect, bounds: Vector4) -> void:
	if not is_instance_valid(card):
		return
	var rect := _map_rect(bounds)
	card.position = rect.position
	card.size = rect.size


func _place_number(label: Label, model: Vector2) -> void:
	var font := ToonGui.font()
	var line_px := _TEXT_SCALE / (_head_card.w - _head_card.y) * _face_area.size.y
	var probe := 64
	var font_px := maxi(int(round(line_px / (font.get_height(probe) / float(probe)))), 1)
	# Plain black, the DirectLabel default. An outline shoves the digits off the eyes.
	ToonGui.style_label(label, Color.BLACK, font_px, Color(0, 0, 0, 0), 0)
	var width := maxf(font.get_string_size("120", HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x + 4.0, line_px)
	var height := font.get_height(font_px)
	var eye := _map_point(model.x, model.y)
	var baseline_y := eye.y + float(font_px) * _INK_ABOVE
	label.size = Vector2(width, height)
	label.position = Vector2(eye.x - width * 0.5, baseline_y - font.get_ascent(font_px))


func _map_rect(bounds: Vector4) -> Rect2:
	var left := _map_point(bounds.x, bounds.w)
	var right := _map_point(bounds.z, bounds.y)
	return Rect2(left.x, left.y, right.x - left.x, right.y - left.y)


func _map_point(x: float, z: float) -> Vector2:
	var px := (x - _head_card.x) / (_head_card.z - _head_card.x) * _face_area.size.x
	var py := (_head_card.w - z) / (_head_card.w - _head_card.y) * _face_area.size.y
	return _face_area.position + Vector2(px, py)


func _card(texture: Texture2D) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(rect)
	return rect


func _number() -> Label:
	var label := Label.new()
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return label
