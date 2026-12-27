class_name GagPanel
extends Control

## The gags Tutorial Tom hands over, on a card like the Gag Shop's. It opens
## where quest_assign_101 has the inventory: parented to the camera at
## (-0.77, 7.42, 1.11) and scaled to (3, 0.01, 3).

const _BOARD := preload("res://scenes/battle/gag_board.gd")
const _ART := preload("res://scenes/shticker/card_art.gd")
const _BLUE := Color(0.2, 0.55, 0.95)
const _CAM_X := -0.77
const _CAM_Y := 7.42
const _CAM_Z := 1.11
const _INV_SCALE := 3.0
const _ROW_W := 1.6667
const _ROW_H := 0.1252
const _PITCH := 0.12

var _board := _BOARD.new()


func setup(loadout: ToonLoadout) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false
	_board.loadout = loadout
	_board.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_board)


## Grow from the inventory origin. 0.01 is the quest's starting scale; 3 is
## the scale it finishes at.
func opening_scale() -> float:
	return 0.01 / _INV_SCALE


func layout_quest(view: Vector2) -> void:
	position = Vector2.ZERO
	size = view
	# Horizontal fov is 52. One aspect unit is half the screen height.
	var span := view.x / maxf(view.y, 1.0) / (_CAM_Y * tan(deg_to_rad(26.0))) * view.y * 0.5
	pivot_offset = view * 0.5 + Vector2(_CAM_X, -_CAM_Z) * span
	var box := Vector2(_ROW_W, _ROW_H + _PITCH * (ToonLoadout.TRACK_COUNT - 1)) * _INV_SCALE * span
	# A little higher and shorter than the quest's, so the floor doesn't hide the last row.
	var top := pivot_offset - Vector2(box.x * 0.5, _ROW_H * _INV_SCALE * span * 0.5 + view.y * 0.05)
	_board.fit(Rect2(top, box * Vector2(1.0, 0.93)))
	queue_redraw()


func refresh() -> void:
	_board.refresh()


func slot_center(track: int, level: int) -> Vector2:
	return _board.slot_center(track, level)


func _draw() -> void:
	if _board.size.x < 1.0:
		return
	var k := _board.size.x / 616.0
	_ART.card(self, Rect2(_board.position, _board.size).grow(18.0 * k), 26.0 * k, _BLUE, 7.0 * k)
