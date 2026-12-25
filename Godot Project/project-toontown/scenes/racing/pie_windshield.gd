extends Control

## DistributedVehicle.splatPie. Six lumps of cream land on the view, creep down
## it, and are gone after fifteen seconds. Another pie puts fresh ones up.

const _COUNT := 6
const _LASTS := 15.0
const _CREAM := Color(1.0, 0.97, 0.86)
const _SHADE := Color(0.93, 0.84, 0.62)

var _left := 0.0
var _lumps: Array[Dictionary] = []


func _init() -> void:
	name = "Windshield"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	visible = false


func splat() -> void:
	_left = _LASTS
	_lumps.clear()
	for index in _COUNT:
		var rim := PackedFloat32Array()
		for step in 9:
			rim.append(randf_range(0.7, 1.0) if step % 2 == 0 else randf_range(0.45, 0.62))
		_lumps.append({
			"at": Vector2(randf_range(-0.3, 0.3) + (float(index) / float(_COUNT - 1) - 0.5) * 1.6, randf_range(-0.8, 0.7)),
			"size": Vector2(randf_range(0.22, 0.36), randf_range(0.22, 0.36)),
			"turn": randf_range(0.0, TAU),
			"rim": rim,
			"speed": randf_range(0.0, 0.2),
		})
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if _left <= 0.0:
		return
	_left -= delta
	for lump in _lumps:
		lump["speed"] = float(lump["speed"]) + randf_range(0.0, 0.25 * delta)
		lump["at"] = (lump["at"] as Vector2) + Vector2(0.0, float(lump["speed"]) * delta)
	if _left <= 0.0:
		_lumps.clear()
		visible = false
	queue_redraw()


func _draw() -> void:
	var unit := size.y * 0.5
	var fade := clampf(_left, 0.0, 1.0)
	for lump in _lumps:
		var middle := size * 0.5 + (lump["at"] as Vector2) * unit
		var reach := (lump["size"] as Vector2) * unit
		_blob(middle + Vector2(0.0, reach.y * 0.08), reach, lump, Color(_SHADE, fade))
		_blob(middle, reach * 0.92, lump, Color(_CREAM, fade))


func _blob(middle: Vector2, reach: Vector2, lump: Dictionary, color: Color) -> void:
	var rim := lump["rim"] as PackedFloat32Array
	var shape := PackedVector2Array()
	for step in 54:
		# Smooth the nine arms into one runny edge.
		var along := float(step) / 54.0 * float(rim.size())
		var here := int(along)
		var far := lerpf(rim[here], rim[(here + 1) % rim.size()], smoothstep(0.0, 1.0, along - float(here)))
		shape.append(middle + Vector2.from_angle(float(lump["turn"]) + TAU * float(step) / 54.0) * reach * far)
	draw_colored_polygon(shape, color)
