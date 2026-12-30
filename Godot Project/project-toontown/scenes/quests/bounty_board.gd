extends Node3D

## The bounty board beside Toon HQ in each playground. It shows this Toon's own Daily,
## Weekly and Just for Fun tasks in chalk, the same ones as the ToonTasks page. The boards
## are the owner's models, one for each playground.

const _MODELS := "res://assets/bounty_boards/"
const _FONT := "res://assets/toons/fonts/ImpressBT.ttf"
const _NAME := "BountyBoard"
## How wide the board stands.
const _SIZE := 9.0
const _CREAM := Color(1.0, 0.96, 0.84)
const _DONE := Color(0.62, 1.0, 0.5)
const _TINTS := {"daily": Color(1.0, 0.72, 0.35), "weekly": Color(0.55, 0.82, 1.0), "fun": Color(1.0, 0.62, 0.85)}
## The chalk area on the model, under the BOUNTY BOARD heading.
const _TOP := 0.085
const _ROW := 0.105
const _WIDE := 0.58
const _PIXEL := 0.0005

## By scene file: the model, where its feet stand, and the way it faces. 0 is toward +Z.
const _SPOTS: Dictionary = {
	"toontown_central.tscn": ["toontown_central", Vector3(43.0, 4.0, -18.0), 0.0],
	"donalds_dock.tscn": ["donalds_dock", Vector3(10.0, 3.5, -96.0), 60.0],
	"daisy_gardens.tscn": ["daisy_gardens", Vector3(-22.0, 0.0, -46.0), 90.0],
	"minnies_melodyland.tscn": ["minnies_melodyland", Vector3(57.0, -14.55, 8.0), -135.0],
	"the_burrrgh.tscn": ["the_burrrgh", Vector3(-90.0, 6.2, -46.0), 50.0],
	"donalds_dreamland.tscn": ["donalds_dreamland", Vector3(-27.0, -14.95, -11.0), 100.0],
	"funny_farm.tscn": ["funny_farm", Vector3(-19.0, 4.1, -98.0), 15.0],
	"acorn_oaks.tscn": ["acorn_acres", Vector3(23.0, 0.1, -97.0), -20.0],
}

var _rows: Array[Array] = []
var _shown := ""


static func place(host: Node) -> void:
	if host == null or Engine.is_editor_hint() or host.get_node_or_null(_NAME) != null:
		return
	var file := host.scene_file_path.get_file()
	if not _SPOTS.has(file):
		return
	var spot: Array = _SPOTS[file]
	var board := (load("res://scenes/quests/bounty_board.gd") as GDScript).new() as Node3D
	board.name = _NAME
	host.add_child(board)
	board.global_position = spot[1] as Vector3
	board.rotation_degrees.y = float(spot[2])
	board.call("_build", String(spot[0]))


func _build(model: String) -> void:
	var packed := load(_MODELS + model + ".glb") as PackedScene
	if packed == null:
		push_error("The bounty board %s is missing" % model)
		return
	var hold := Node3D.new()
	hold.scale = Vector3.ONE * _SIZE
	add_child(hold)
	var look := packed.instantiate() as Node3D
	hold.add_child(look)
	# The feet and the chalk sit at a different depth on each model.
	var feet := 0.46
	var face := 0.07
	for item: Node in look.find_children("*", "MeshInstance3D", true, false):
		var part := item as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if String(part.name).begins_with("BountyBoardTitle"):
			face = part.get_aabb().end.z + 0.002
		else:
			feet = -part.get_aabb().position.y
	hold.position.y = feet * _SIZE
	_solid()
	for index: int in 3:
		var top := _TOP - _ROW * index
		_rows.append([
			_chalk(hold, Vector3(-_WIDE * 0.5, top, face), 74, HORIZONTAL_ALIGNMENT_LEFT),
			_chalk(hold, Vector3(_WIDE * 0.5, top, face), 74, HORIZONTAL_ALIGNMENT_RIGHT),
			_chalk(hold, Vector3(-_WIDE * 0.5, top - 0.046, face), 98, HORIZONTAL_ALIGNMENT_LEFT),
		])
	_write()
	var tick := Timer.new()
	tick.wait_time = 2.0
	tick.autostart = true
	tick.timeout.connect(_write)
	add_child(tick)


func _solid() -> void:
	var body := StaticBody3D.new()
	body.name = "BoardSolid"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9 * _SIZE, 0.92 * _SIZE, 0.16 * _SIZE)
	shape.shape = box
	shape.position.y = box.size.y * 0.5
	body.add_child(shape)
	add_child(body)


func _chalk(hold: Node3D, at: Vector3, size: int, side: HorizontalAlignment) -> Label3D:
	var words := Label3D.new()
	words.font = load(_FONT) as Font
	words.font_size = size
	words.pixel_size = _PIXEL
	words.outline_size = 0
	words.horizontal_alignment = side
	words.double_sided = false
	hold.add_child(words)
	words.position = at
	return words


## Writes the tasks again when one of them has changed.
func _write() -> void:
	if not is_instance_valid(ToonTasks._live):
		return
	var cards := ToonTasks._live.special_cards()
	var now := ""
	for card: Dictionary in cards:
		now += "%d %d %s %s," % [int(card["id"]), int(card["progress"]), card["ready"], card["collected"]]
	if now == _shown and now != "":
		return
	_shown = now
	for index: int in _rows.size():
		var row := _rows[index]
		var title := row[0] as Label3D
		var count := row[1] as Label3D
		var words := row[2] as Label3D
		if index >= cards.size():
			title.text = ""
			count.text = ""
			words.text = "Come back soon!" if index == 1 and cards.is_empty() else ""
			words.modulate = _CREAM
			continue
		var card := cards[index]
		title.text = String(card["headline"])
		title.modulate = _TINTS.get(String(card["special"]), _CREAM)
		words.text = String(card["caption"])
		words.modulate = _CREAM
		if bool(card["collected"]):
			count.text = "All done!"
		elif bool(card["ready"]):
			count.text = "Collect it!"
		else:
			count.text = "%d of %d" % [int(card["progress"]), int(card["goal"])]
		count.modulate = _DONE if bool(card["ready"]) or bool(card["collected"]) else _CREAM
		_fit(words)


## A long task is written smaller so it stays on the chalk.
func _fit(words: Label3D) -> void:
	var wide := words.font.get_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, words.font_size).x * _PIXEL
	words.pixel_size = _PIXEL * minf(1.0, _WIDE / maxf(wide, 0.001))
