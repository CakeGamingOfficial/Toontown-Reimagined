extends Control

## How far this Toon is through each playground's taskline, on the ToonTasks page of the book:
## the eight playgrounds on the left, then the Cog HQs and the Silly Meter on the right.

const _ART := preload("res://scenes/shticker/card_art.gd")
const _ICONS := preload("res://scenes/quests/task_icons.gd")
const _STAR := Color(1.0, 0.82, 0.2)
## Each playground's own colors, light and dark.
const _LOOK: Dictionary = {
	2000: ["Toontown Central", Color(1.0, 0.62, 0.3), Color(0.86, 0.32, 0.12)],
	1000: ["Donald's Dock", Color(0.42, 0.78, 1.0), Color(0.12, 0.42, 0.85)],
	5000: ["Daisy Gardens", Color(0.62, 0.88, 0.35), Color(0.2, 0.58, 0.2)],
	4000: ["Minnie's Melodyland", Color(1.0, 0.56, 0.78), Color(0.83, 0.2, 0.52)],
	9000: ["Donald's Dreamland", Color(0.7, 0.6, 1.0), Color(0.38, 0.25, 0.8)],
	3000: ["The Brrrgh", Color(0.62, 0.92, 1.0), Color(0.2, 0.6, 0.82)],
	19000: ["Acorn Acres", Color(0.9, 0.7, 0.42), Color(0.6, 0.35, 0.14)],
	7000: ["Funny Farm", Color(1.0, 0.85, 0.35), Color(0.88, 0.52, 0.08)],
	11000: ["Sellbot HQ", Color(0.95, 0.55, 0.68), Color(0.66, 0.18, 0.36)],
	12000: ["Cashbot HQ", Color(0.55, 0.85, 0.55), Color(0.15, 0.5, 0.3)],
	13000: ["Lawbot HQ", Color(0.6, 0.75, 0.98), Color(0.2, 0.34, 0.7)],
	10000: ["Bossbot HQ", Color(0.85, 0.68, 0.5), Color(0.5, 0.3, 0.16)],
	14000: ["Protobot HQ", Color(0.8, 0.62, 1.0), Color(0.46, 0.2, 0.72)],
	20000: ["Cog Nation", Color(0.72, 0.78, 0.86), Color(0.34, 0.4, 0.5)],
}

var _rows: Array[Dictionary] = []
var _hard := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_rows(rows: Array[Dictionary], hard: bool) -> void:
	_rows = rows
	_hard = hard
	queue_redraw()


func _draw() -> void:
	var unit := size.y / 100.0
	var left := _rows.filter(func(row: Dictionary) -> bool: return bool(row["playground"]))
	var right := _rows.filter(func(row: Dictionary) -> bool: return not bool(row["playground"]))
	var wide := size.x * 0.49
	_column(left, Rect2(0.0, 0.0, wide, size.y), "Playgrounds", _ICONS.STORY)
	var below := _column(right, Rect2(size.x - wide, 0.0, wide, size.y), "Cog HQs", _ICONS.HQ)
	var whole := Vector2i.ZERO
	for row: Dictionary in _rows:
		whole += Vector2i(int(row["done"]), int(row["all"]))
	var box := Rect2(size.x - wide, below + unit * 2.0, wide, size.y - below - unit * 2.0)
	_ART.card(self, box, unit * 3.0, Color(1.0, 0.93, 0.7), unit * 0.9)
	_ART.write(self, "The whole story", box.position + Vector2(wide * 0.5, box.size.y * 0.24), int(unit * 5.0), wide * 0.9, _ART.INK)
	_bar(Rect2(box.position + Vector2(wide * 0.06, box.size.y * 0.42), Vector2(wide * 0.88, box.size.y * 0.26)), whole, [Color(1.0, 0.8, 0.3), Color(0.9, 0.45, 0.1)], unit)
	var words := "Hard Mode is on" if _hard else "%d of %d steps finished" % [whole.x, whole.y]
	_ART.write(self, words, box.position + Vector2(wide * 0.5, box.size.y * 0.84), int(unit * 3.6), wide * 0.9, Color(0.75, 0.12, 0.08) if _hard else Color(0.35, 0.28, 0.5))


## Draws the rows and says how far down they came.
func _column(rows: Array, box: Rect2, heading: String, mark: Texture2D) -> float:
	var unit := size.y / 100.0
	_ICONS.draw_line_mark(self, mark, box.position + Vector2(unit * 4.0, unit * 3.4), unit * 7.5)
	_ART.write(self, heading, box.position + Vector2(box.size.x * 0.5, unit * 3.4), int(unit * 5.4), box.size.x * 0.7, _ART.INK)
	var tall := (size.y - unit * 7.5) / 8.0
	# The card with the whole story on it needs its room below the right side.
	if rows.size() == 7:
		tall = unit * 10.1
	for index: int in rows.size():
		_row(rows[index], Rect2(box.position.x, box.position.y + unit * 7.5 + tall * index, box.size.x, tall - unit * 1.3))
	return box.position.y + unit * 7.5 + tall * rows.size()


func _row(row: Dictionary, box: Rect2) -> void:
	var unit := size.y / 100.0
	var look: Array = _LOOK.get(int(row["hood"]), ["", Color.WHITE, Color.GRAY])
	if bool(row["side"]):
		look = ["Silly Meter", Color(1.0, 0.6, 0.82), Color(0.88, 0.18, 0.45)]
	var found := Vector2i(int(row["done"]), int(row["all"]))
	var whole := found.x >= found.y
	var closed := found.x == 0 and not bool(row["open"])
	_ART.card(self, box, unit * 2.2, Color(1.0, 0.98, 0.9) if bool(row["open"]) else Color(0.93, 0.92, 0.95), unit * (1.0 if bool(row["open"]) else 0.5))
	var px := int(unit * 3.7)
	var ink := Color(0.45, 0.42, 0.52) if closed else _ART.INK
	draw_string(ToonGui.font(), box.position + Vector2(box.size.x * 0.04, unit * 4.3), String(look[0]), HORIZONTAL_ALIGNMENT_LEFT, box.size.x * 0.62, px, ink)
	var state := "Finished!" if whole else ("Not open yet" if closed else "%d of %d" % [found.x, found.y])
	draw_string(ToonGui.font(), box.position + Vector2(box.size.x * 0.5, unit * 4.3), state, HORIZONTAL_ALIGNMENT_RIGHT, box.size.x * 0.46, int(unit * 3.1), Color(0.1, 0.5, 0.16) if whole else ink)
	_bar(Rect2(box.position.x + box.size.x * 0.04, box.end.y - unit * (4.6 if box.size.y > unit * 9.5 else 3.9), box.size.x * (0.8 if whole else 0.92), unit * (3.4 if box.size.y > unit * 9.5 else 3.0)), found, [look[1], look[2]], unit, closed)
	if whole:
		var at := Vector2(box.end.x - box.size.x * 0.075, box.end.y - unit * 3.1)
		if bool(row["hard"]):
			_ICONS.draw_line_mark(self, _ICONS.FLAME, at, unit * 5.4)
		else:
			_star(at, unit * 2.5)


func _bar(box: Rect2, found: Vector2i, colors: Array, unit: float, faded := false) -> void:
	var curve := box.size.y * 0.5
	_ART.blob(self, box.grow(unit * 0.35), curve + unit * 0.35, _ART.INK, _ART.INK)
	_ART.blob(self, box, curve, Color(0.78, 0.76, 0.86), Color(0.88, 0.87, 0.94))
	var part := float(found.x) / maxf(float(found.y), 1.0)
	if part > 0.0:
		_ART.blob(self, Rect2(box.position, Vector2(maxf(box.size.x * part, box.size.y), box.size.y)), curve, colors[0], colors[1])
	if not faded:
		_ART.write(self, "%d%%" % floori(part * 100.0), box.get_center() + Vector2(0.0, box.size.y * 0.04), int(box.size.y * 0.82), box.size.x * 0.5, Color.WHITE, _ART.INK, maxi(int(box.size.y * 0.26), 2))


func _star(at: Vector2, reach: float) -> void:
	for turn: Array in [[reach * 1.35, _ART.INK], [reach, _STAR]]:
		var points := PackedVector2Array()
		for index: int in 10:
			points.append(at + Vector2.from_angle(index * PI / 5.0 - PI / 2.0) * float(turn[0]) * (1.0 if index % 2 == 0 else 0.5))
		draw_colored_polygon(points, turn[1])
