extends CanvasLayer

## The boss's health, across the top middle of the screen. boss_rounds.gd calls
## show_health every frame of the last round, then finish or hide_bar after it.

const _UI := preload("res://scenes/shticker/ui_settings.gd")
const _SHADER := preload("res://scenes/cog_hq/boss_bar.gdshader")
const _WIDE := 1.15
const _TALL := 0.088
const _TOP := 0.855
## The gears, against half the height of the bar.
const _GEAR := 1.55
const _FADE := 0.35
## How long the pale part waits before it follows a hit down.
const _LAG := 0.45
## How long an empty bar stays up.
const _LINGER := 1.4
## Each department's own metal.
const _METAL := {
	"V.P.": Color(0.5, 0.2, 0.31),
	"Chief Justice": Color(0.23, 0.33, 0.56),
	"C.F.O.": Color(0.2, 0.47, 0.29),
	"C.E.O.": Color(0.5, 0.31, 0.18),
	"C.R.D.": Color(0.62, 0.38, 0.14),
}
const _STEEL := Color(0.48, 0.5, 0.56)
## At this share he is nearly beaten: the bar glows and the gears smoke.
const _LOW := 0.2
const _INK := Color(0.1, 0.08, 0.16)

var _face: Control
var _name: Label
var _count: Label
var _max := 1.0
var _target := 0.0
var _shown := 0.0
var _trail := 0.0
var _wait := 0.0
var _flash := 0.0
var _open := false
var _over := false
var _left := 0.0
var _px := 0
var _art: ColorRect
var _look: ShaderMaterial
var _smoke: Control
var _puffs: Array[Dictionary] = []
var _puff_wait := 0.0
var _spin := 0.0
var _speed := 0.0
var _shake := 0.0
var _pulse := 0.0
var _slide := 0.0


func _init() -> void:
	layer = 28


func _ready() -> void:
	_face = Control.new()
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.modulate.a = 0.0
	add_child(_face)
	_look = ShaderMaterial.new()
	_look.shader = _SHADER
	_art = ColorRect.new()
	_art.material = _look
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.add_child(_art)
	_smoke = Control.new()
	_smoke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_smoke.draw.connect(_paint_smoke)
	_face.add_child(_smoke)
	_name = _label()
	_count = _label()
	visible = false


func _label() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_face.add_child(label)
	return label


func show_health(title: String, health: float, most: float) -> void:
	_max = maxf(most, 1.0)
	health = clampf(health, 0.0, _max)
	if not _open:
		_open = true
		_over = false
		_shown = health
		_trail = health
		_target = health
		_flash = 0.0
		_shake = 0.0
		_puffs.clear()
	if health < _target - 0.01:
		_flash = 1.0
		_wait = _LAG
		_jolt((_target - health) / _max)
	_target = health
	_name.text = title
	var metal: Color = _METAL.get(title, _STEEL)
	_look.set_shader_parameter("metal", Vector3(metal.r, metal.g, metal.b))


## A hit turns the gears and rattles the bar, a big one more than a small one.
func _jolt(share: float) -> void:
	var force := clampf(share * 9.0, 0.15, 1.0)
	_shake = maxf(_shake, force)
	_speed = minf(_speed + 4.0 + 12.0 * force, 18.0)


## Beaten. The bar runs out, waits a moment and goes.
func finish() -> void:
	if not _open or _over:
		return
	_target = 0.0
	_wait = _LAG
	_over = true
	_left = _LINGER
	_flash = 1.0
	_jolt(1.0)
	for i in 7:
		_puff(-1.0)
		_puff(1.0)


## For the stream HUD. Empty while the bar is away.
func reading() -> Dictionary:
	if not _open or _name == null:
		return {}
	return {"name": _name.text, "hp": ceili(_target), "max_hp": roundi(_max)}


func hide_bar() -> void:
	_open = false


func _process(delta: float) -> void:
	if _over:
		_left -= delta
		if _left <= 0.0:
			_open = false
			_over = false
	_slide = move_toward(_slide, 1.0 if _open else 0.0, delta / _FADE)
	_face.modulate.a = clampf(_slide * 2.0, 0.0, 1.0)
	visible = _slide > 0.0
	if not visible:
		return
	_shown = lerpf(_shown, _target, 1.0 - exp(-14.0 * delta))
	if absf(_shown - _target) < 0.2:
		_shown = _target
	_wait -= delta
	if _trail < _shown:
		_trail = _shown
	elif _wait <= 0.0:
		_trail = move_toward(_trail, _shown, _max * 0.45 * delta)
	_flash = maxf(_flash - delta * 4.0, 0.0)
	_shake = move_toward(_shake, 0.0, delta * 2.6)
	_speed = lerpf(_speed, 0.0, 1.0 - exp(-2.4 * delta))
	_spin = fposmod(_spin + (_speed + 0.25) * delta, TAU)
	var low := _target <= _max * _LOW
	_pulse = fposmod(_pulse + delta * 1.6, 1.0) if low else 0.0
	_count.text = "%d / %d" % [ceili(_target), roundi(_max)]
	_layout()
	_tick_smoke(delta, low and not _over)
	_dress(low)


func _layout() -> void:
	var view := _face.get_viewport_rect().size
	var unit := view.y * 0.5
	# On a narrow window the bar stays clear of the buttons in the corners.
	var wide := minf(_WIDE, view.x / maxf(unit, 1.0) * 0.5)
	ToonGui.place(_face, view, 0.0, _TOP, wide, _TALL)
	var size := _face.size
	# It drops in from above, a little too far, and settles.
	var in_by := ease_back(_slide) if _open else _slide
	var push := _UI.shift("boss_bar", Rect2(_face.position - Vector2(size.y, size.y * 1.05), size + Vector2(size.y * 2.0, size.y * 1.5)), view)
	_face.position += push
	# Moved away from the top, it only fades in.
	if push == Vector2.ZERO:
		_face.position.y -= (1.0 - in_by) * size.y * 2.6
	var beat := Time.get_ticks_msec() * 0.001
	_face.position += Vector2(sin(beat * 71.0), cos(beat * 83.0)) * _shake * _shake * size.y * 0.16
	var pad := size.y * 1.1
	_art.position = -Vector2(pad, pad)
	_art.size = size + Vector2(pad, pad) * 2.0
	_name.position = Vector2(0.0, -size.y * 1.02)
	_name.size = Vector2(size.x, size.y)
	_count.position = Vector2.ZERO
	_count.size = size
	var px := maxi(int(size.y * 0.84), 12)
	if px == _px:
		return
	_px = px
	ToonGui.style_label(_name, Color(1.0, 0.97, 0.88), px, _INK, maxi(px / 3, 4))
	ToonGui.style_label(_count, Color(1, 1, 1), maxi(int(px * 0.76), 11), _INK, maxi(px / 3, 4))


static func ease_back(t: float) -> float:
	var u := t - 1.0
	return 1.0 + 2.2 * u * u * u + 1.2 * u * u


func _dress(low: bool) -> void:
	var tone := _tone(_shown / _max)
	var beat := 0.5 - 0.5 * cos(_pulse * TAU)
	if low:
		tone = tone.lerp(Color(1.0, 0.45, 0.35), beat * 0.5)
	_look.set_shader_parameter("area", _art.size)
	_look.set_shader_parameter("bar", _face.size * 0.5)
	_look.set_shader_parameter("gear", _face.size.y * 0.5 * _GEAR)
	_look.set_shader_parameter("fill", _shown / _max)
	_look.set_shader_parameter("trail", _trail / _max)
	_look.set_shader_parameter("spin", _spin)
	_look.set_shader_parameter("flash", _flash)
	_look.set_shader_parameter("alarm", beat if low and not _over else 0.0)
	_look.set_shader_parameter("tone", Vector3(tone.r, tone.g, tone.b))


## Smoke is kept in bar heights, so it grows and shrinks with the window.
func _puff(side: float) -> void:
	_puffs.append({
		"side": side,
		"at": Vector2(randf_range(-0.35, 0.35), randf_range(-0.4, 0.1)),
		"go": Vector2(side * randf_range(0.2, 0.9), randf_range(-1.5, -0.8)),
		"big": randf_range(0.22, 0.36),
		"age": 0.0,
		"life": randf_range(0.7, 1.1),
	})


func _tick_smoke(delta: float, smoking: bool) -> void:
	_puff_wait -= delta
	if smoking and _puff_wait <= 0.0:
		_puff_wait = 0.13
		_puff(-1.0)
		_puff(1.0)
	if _puffs.is_empty():
		return
	for puff in _puffs:
		puff["age"] += delta
		puff["at"] += puff["go"] * delta
	_puffs = _puffs.filter(func(puff: Dictionary) -> bool: return puff["age"] < puff["life"])
	_smoke.queue_redraw()


func _paint_smoke() -> void:
	var size := _face.size
	for puff in _puffs:
		var t: float = puff["age"] / puff["life"]
		var spot: Vector2 = puff["at"] * size.y + Vector2(size.x if puff["side"] > 0.0 else 0.0, size.y * 0.5)
		var big: float = puff["big"] * size.y * (0.6 + 1.1 * t)
		var fade := (1.0 - t) * minf(t * 6.0, 1.0)
		_smoke.draw_circle(spot, big, Color(0.3, 0.29, 0.34, fade * 0.55), true, -1.0, true)
		_smoke.draw_circle(spot - Vector2(big, big) * 0.2, big * 0.68, Color(0.62, 0.6, 0.66, fade * 0.6), true, -1.0, true)


## The same steps as the light on a Cog's chest: green, yellow, orange and red.
static func _tone(health: float) -> Color:
	if health > 0.7:
		return Color(0.3, 0.82, 0.32)
	if health > 0.3:
		return Color(0.98, 0.78, 0.12)
	if health > 0.1:
		return Color(0.97, 0.55, 0.16)
	return Color(0.9, 0.2, 0.18)
