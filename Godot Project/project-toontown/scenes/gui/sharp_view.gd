extends Control

## A window onto a SubViewport, for a Toon, kart or prize shown inside a menu. The UI is laid
## out as if the screen were 720 tall and then scaled to the real window. A
## SubViewportContainer would draw its picture at the small size and blow it up, so this one
## draws it with as many pixels as it really covers.

var _view: SubViewport
var _shown := Vector2i.ZERO


func _init() -> void:
	child_entered_tree.connect(_took)
	resized.connect(_fit)


func _process(_delta: float) -> void:
	_fit()


func _draw() -> void:
	if _view != null and is_instance_valid(_view):
		draw_texture_rect(_view.get_texture(), Rect2(Vector2.ZERO, size), false)


func _took(node: Node) -> void:
	if node is SubViewport:
		_view = node as SubViewport
		_fit.call_deferred()
		queue_redraw()


func _fit() -> void:
	if _view == null or not is_instance_valid(_view) or not is_inside_tree() or not is_visible_in_tree():
		return
	var grown := get_viewport().get_final_transform().get_scale() * get_global_transform().get_scale().abs()
	var pixels := Vector2i((size * grown).round()).clamp(Vector2i(2, 2), Vector2i(4096, 4096))
	if pixels != _shown or _view.size != pixels:
		_shown = pixels
		_view.size = pixels
		queue_redraw()
