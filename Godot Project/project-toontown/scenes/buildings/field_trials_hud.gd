extends "res://scenes/buildings/field_coins_hud.gd"
## What Trial and Error puts on the screen. It is Inflation's, with the four Think Tanks in
## place of the Money Bags and this room's own map.

const _ROOM_PLACE := preload("res://scenes/buildings/field_trials_place.gd")
const _STEEL := Color(0.72, 0.75, 0.78)
const _BLUEPRINT := Color(0.28, 0.5, 0.85)
const _LIT := Color(1.0, 0.2, 0.1)
const _UNLIT := Color(0.3, 0.32, 0.36)
const _DRAFT := Color(0.97, 0.97, 1.0)

## The map's moving marks, set ten times a second by whoever owns this.
var lit := PackedByteArray()
var draft_at := PackedVector2Array()


func _ready() -> void:
	super()
	_row_title.text = "THINK TANKS:"


func set_title(line: String) -> void:
	if _row_title.text != line:
		_row_title.text = line


func _draw_room() -> void:
	_block(Vector2.ZERO, Vector2(92.0, 92.0), Color(0.12, 0.14, 0.2))
	_block(Vector2(-22.0, 0.0), Vector2(44.0, 88.0), _STEEL)
	_block(Vector2(22.0, 0.0), Vector2(44.0, 88.0), _BLUEPRINT)
	var room := place as _ROOM_PLACE
	for index: int in room.first_stand:
		var way := room.turn[index]
		var half := room.half[index] + Vector2.ONE * maxf(room.rounded[index], 0.4)
		_room.draw_set_transform(_spot(room.at[index]), atan2(-way.y, way.x), _room.size / 100.0)
		_room.draw_rect(Rect2(-half, half * 2.0), Color(0.16, 0.18, 0.26) if room.bouncy[index] == 1 or room.high[index] > 12.0 else Color(0.45, 0.5, 0.6))
	_room.draw_set_transform(Vector2.ZERO)
	_block(Vector2(0.0, -44.5), Vector2(16.0, 4.0), _GREEN if _opened else _RED)


func _draw_marks() -> void:
	var one := _marks.size.x / 100.0
	var room := place as _ROOM_PLACE
	for index: int in room.bubbles.size():
		if pig_left[index]:
			_dot(room.bubbles[index], 2.6 * one, _PINK)
	for index: int in mini(lit.size(), room.buttons.size()):
		_dot(room.buttons[index], (4.0 if lit[index] == 1 else 2.2) * one, _LIT if lit[index] == 1 else _UNLIT)
	for at: Vector2 in draft_at:
		_dot(at, 2.6 * one, _DRAFT)
