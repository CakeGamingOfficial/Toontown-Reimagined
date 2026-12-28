extends Node3D

## The Toon Platoon board in every Toon HQ, as DistributedHQInterior writes it: the
## title, then ten rows with a star, a score and a name. Empty rows are dashes.

const _GUI := preload("res://scenes/toons/toon_gui.gd")
const _PLATOON := preload("res://scenes/streets/toon_platoon.gd")
const _STAR := preload("res://assets/interiors/hq/name_star.png")
const _FONT := 96
const _ROW_SIZE := 0.9
## From the names' left edge to the board's frame.
const _NAME_ROOM := 12.6
## TrophyStarLevels, highest first: the score, the star's color, size and degrees a second.
const _STARS: Array[Array] = [
	[100, Color(1.0, 1.0, 0.0), 0.8, 15.0],
	[75, Color(1.0, 1.0, 0.0), 0.8, 0.0],
	[50, Color(0.8, 0.8, 0.8), 0.6, 10.0],
	[30, Color(0.8, 0.8, 0.8), 0.6, 0.0],
	[20, Color(0.9, 0.6, 0.2), 0.6, 8.0],
	[10, Color(0.9, 0.6, 0.2), 0.6, 0.0],
]

var _names: Array[Label3D] = []
var _scores: Array[Label3D] = []
var _stars: Array[Sprite3D] = []
var _speeds: PackedFloat32Array = []


## buildLeaderBoard puts it on empty_board, which every HQ room has.
static func hang(room: Node) -> void:
	var board := room.find_child("empty_board", true, false) as Node3D
	if board == null:
		return
	var mount: Node3D = board
	if board.get_child_count() > 0 and board.get_child(0) is Node3D:
		mount = board.get_child(0) as Node3D
	var platoon: Node3D = load("res://scenes/interiors/platoon_board.gd").new()
	platoon.name = "LeaderBoard"
	platoon.position = Vector3(0.1, 0.0, 4.5)
	platoon.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	platoon.scale = Vector3(0.9, 0.9, 0.9)
	mount.add_child(platoon)


func _ready() -> void:
	# The board's own up is Z, so everything on it is stood up to face the room.
	var title := _words(Vector3(0.0, 0.0, 0.3), 1.0, HORIZONTAL_ALIGNMENT_CENTER, Color(0.5, 0.75, 0.7))
	title.font = _GUI.sign_font()
	title.text = "Toon Platoon"
	for index: int in _PLATOON.LEADERS:
		var down := 0.3 - 1.0 - float(index)
		_names.append(_words(Vector3(-4.0, 0.0, down), _ROW_SIZE, HORIZONTAL_ALIGNMENT_LEFT, Color(1.0, 1.0, 1.0, 0.7)))
		_scores.append(_words(Vector3(-4.6, 0.0, down), 1.0, HORIZONTAL_ALIGNMENT_RIGHT, Color(1.0, 1.0, 0.1, 0.7)))
		var star := Sprite3D.new()
		star.texture = _STAR
		star.pixel_size = 1.0 / _STAR.get_width()
		star.position = Vector3(-6.6, 0.0, down)
		star.rotation_degrees.x = 90.0
		star.visible = false
		add_child(star)
		_stars.append(star)
		_speeds.append(0.0)
	var net := ToonNet.live()
	if net != null:
		net.state_changed.connect(_on_state)
		net.districts_changed.connect(_refresh)
	_refresh()


func _process(_delta: float) -> void:
	for index: int in _stars.size():
		if _speeds[index] > 0.0:
			_stars[index].rotation_degrees = Vector3(90.0, 0.0, -fmod(Time.get_ticks_msec() * 0.001 * _speeds[index], 360.0))


func _on_state(channel: String) -> void:
	if channel == _PLATOON.CHANNEL:
		_refresh()


func _refresh() -> void:
	var rows := _PLATOON.leaders(ToonNet.district_id())
	for index: int in _names.size():
		var filled := index < rows.size()
		var row: Array = rows[index] if filled else ["-", 0]
		_fit(_names[index], String(row[0]))
		_scores[index].text = str(int(row[1])) if filled else "-"
		_award(index, int(row[1]))


func _award(index: int, score: int) -> void:
	var star := _stars[index]
	star.visible = false
	_speeds[index] = 0.0
	star.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	for level: Array in _STARS:
		if score < int(level[0]):
			continue
		star.visible = true
		star.modulate = level[1]
		star.scale = Vector3.ONE * float(level[2])
		_speeds[index] = float(level[3])
		return


## A very long name shrinks to stay on the board.
func _fit(label: Label3D, text: String) -> void:
	label.text = text
	var wide := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _FONT).x * _ROW_SIZE / _FONT
	label.pixel_size = _ROW_SIZE / _FONT * minf(1.0, _NAME_ROOM / maxf(wide, 0.01))


func _words(at: Vector3, size: float, side: HorizontalAlignment, color: Color) -> Label3D:
	var label := Label3D.new()
	label.font = _GUI.font()
	label.font_size = _FONT
	label.pixel_size = size / _FONT
	label.outline_size = 0
	label.modulate = color
	label.double_sided = false
	label.horizontal_alignment = side
	label.position = at
	label.rotation_degrees.x = 90.0
	add_child(label)
	return label
