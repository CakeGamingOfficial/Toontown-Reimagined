extends Node3D

## The best times on one of the Speedway's three leaderboards. The words sit on the
## board's own screen: the track and period on top, then ten places in two columns.

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _RULES := preload("res://scenes/racing/kart_rules.gd")
const _INK := Color(0.1, 0.36, 0.42)
const _FONT := 64
## The part of the sign inside the frame and the bulbs, in the sign's own size.
const _SCREEN := Vector2(0.84, 0.86)
const _PLACES := 10

var _area := Vector2.ZERO
var _title: Label3D
var _period: Label3D
var _names: Array[Label3D] = []
var _times: Array[Label3D] = []


## `sign` is the board's front panel. `middle` is the center of the ring the boards stand in.
func hang(the_sign: MeshInstance3D, middle: Vector3) -> void:
	var box := the_sign.get_aabb()
	var thin := box.size.min_axis_index()
	var out := the_sign.global_basis[thin].normalized()
	var hub := the_sign.global_transform * box.get_center()
	if out.dot(Vector3(hub.x - middle.x, 0.0, hub.z - middle.z)) < 0.0:
		out = -out
	out = Vector3(out.x, 0.0, out.z).normalized()
	var across := Vector3.UP.cross(out)
	var wide := 0.0
	var tall := 0.0
	for axis: int in 3:
		if axis == thin:
			continue
		var reach := the_sign.global_basis[axis] * box.size[axis]
		wide = maxf(wide, absf(reach.dot(across)))
		tall = maxf(tall, absf(reach.y))
	_area = Vector2(wide, tall) * _SCREEN
	# The screen is set back behind the frame.
	var into := the_sign.global_transform.affine_inverse()
	var hit := the_sign.mesh.generate_triangle_mesh().intersect_ray(into * (hub + out * 4.0), (into.basis * -out).normalized())
	var face: Vector3 = the_sign.global_transform * (hit["position"] as Vector3) if not hit.is_empty() else hub + out * 0.3
	global_transform = Transform3D(Basis(across, Vector3.UP, out), face + out * 0.05)
	_build()


func show_times(track: String, period: String, rows: Array) -> void:
	_say(_title, track, _area.x)
	_say(_period, period, _area.x)
	for place: int in _PLACES:
		var row: Variant = rows[place] if place < rows.size() else null
		var filled := row is Array and (row as Array).size() >= 4
		_say(_names[place], "%d. %s" % [place + 1, String((row as Array)[3])] if filled else "", _area.x * 0.32)
		_say(_times[place], _RULES.clock(float((row as Array)[0])) if filled else "", _area.x * 0.15)


func _build() -> void:
	var top := _area.y * 0.5
	_title = _words(Vector2(0.0, top - _area.y * 0.09), _area.y * 0.15, HORIZONTAL_ALIGNMENT_CENTER)
	_period = _words(Vector2(0.0, top - _area.y * 0.23), _area.y * 0.1, HORIZONTAL_ALIGNMENT_CENTER)
	for place: int in _PLACES:
		var left := _area.x * (-0.5 if place < 5 else 0.035)
		var down := top - _area.y * (0.375 + 0.135 * (place % 5))
		_names.append(_words(Vector2(left, down), _area.y * 0.105, HORIZONTAL_ALIGNMENT_LEFT))
		_times.append(_words(Vector2(left + _area.x * 0.465, down), _area.y * 0.105, HORIZONTAL_ALIGNMENT_RIGHT))


func _words(at: Vector2, tall: float, side: HorizontalAlignment) -> Label3D:
	var label := Label3D.new()
	label.font = _GUI.sign_font()
	label.font_size = _FONT
	label.outline_size = 0
	label.modulate = _INK
	label.shaded = false
	label.double_sided = false
	label.horizontal_alignment = side
	label.position = Vector3(at.x, at.y, 0.0)
	label.set_meta("size", tall / _FONT)
	add_child(label)
	return label


## A long name shrinks to stay in its column.
func _say(label: Label3D, text: String, most: float) -> void:
	label.text = text
	var size := float(label.get_meta("size"))
	var wide := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _FONT).x * size
	label.pixel_size = size * minf(1.0, most / maxf(wide, 0.01))
