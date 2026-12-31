extends "res://scenes/cog_hq/new_room.gd"

## The last D.A. Office's own room: all four of the original laser games, one after
## another. office_puzzles.gd runs the games. A gate comes down when one is beaten, for
## the whole group. A Toon who trips one is sent back to the start of it.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -196.0))
const SPACE: Array = [[-18.0, 0.0, -196.0, 18.0, 34.0, 0.0]]
const HINT := "Beat all four laser games to reach the door!"
const HARM := 12

const _GAMES: Array = [["Roll", "MineSweeper", "Drag", "Avoid"], ["Avoid", "Roll", "MineSweeper", "Drag"]]
const _NAMES := {"Roll": "MATCHING", "MineSweeper": "SKULL FINDER", "Drag": "THREE IN A ROW", "Avoid": "AVOID THE SKULLS"}
const _OFF := preload("res://assets/cog_hq/audio/LB_laser_beam_off_2.ogg")

const _HALF := 18.0
const _HIGH := 34.0
const _FIRST := -14.0
const _LONG := 34.0
const _EACH := 44.0
const _TALL := 12.0


class Gate:
	var root: Node3D
	var body: StaticBody3D
	var lamp: StandardMaterial3D
	var open := false


var _gates: Array[Gate] = []
var _first := true


## The games in walking order, written the way offices.json writes one.
static func entities(which: int) -> Array[Dictionary]:
	var games: Array[Dictionary] = []
	for index: int in 4:
		games.append({"id": index + 1, "type": "laserField", "cellId": -1, "gridGame": _GAMES[which][index], "gridScaleX": _HALF * 2.0, "gridScaleY": _LONG, "retry": HARM})
	return games


func _build() -> void:
	_skin("wall", "res://assets/cog_hq/hd/bossbot_ceo_1.png", 12.0, Color(1.9, 1.7, 1.55))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_15.png", 12.0)
	_skin("rug", "res://assets/cog_hq/offices/room_8_0.png", 8.0, Color(3.0, 3.0, 3.0))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, -0.5, long * 0.5))
	var iron := plain(Color(0.2, 0.21, 0.24))
	var gold := plain(Color(0.86, 0.66, 0.2))
	for index: int in 4:
		var near := _FIRST - index * _EACH
		var mark := Node3D.new()
		mark.name = "ent-%d" % (index + 1)
		add_child(mark)
		# A field's corner is at its mark. Its X goes across and its Y goes ahead.
		mark.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-_HALF, 0.0, near))
		_block("rug", Vector3(_HALF * 2.0, 0.04, 7.0), Vector3(0.0, 0.02, near + 5.0), false)
		_lamp(Vector3(0.0, _HIGH - 1.0, near - 8.0))
		var board := _piece(BoxMesh.new(), gold, Vector3(0.0, 21.0, near - 0.2))
		(board.mesh as BoxMesh).size = Vector3(25.0, 5.4, 0.6)
		var face := _piece(BoxMesh.new(), iron, Vector3(0.0, 21.0, near))
		(face.mesh as BoxMesh).size = Vector3(24.0, 4.4, 0.7)
		_words("%d  %s" % [index + 1, _NAMES[_GAMES[version][index]]], Vector3(0.0, 20.2, near + 0.4), 0.0, Vector2(21.0, 2.0), Color(1.0, 0.85, 0.4))
		for way: float in [-1.0, 1.0]:
			var rod := _piece(BoxMesh.new(), iron, Vector3(way * 9.0, 28.8, near))
			(rod.mesh as BoxMesh).size = Vector3(0.4, 10.4, 0.4)
		_add_gate(near - _LONG - 1.0)


## A fence of laser beams between two posts.
func _add_gate(along: float) -> void:
	var gate := Gate.new()
	gate.root = Node3D.new()
	add_child(gate.root)
	gate.root.position = Vector3(0.0, 0.0, along)
	gate.lamp = plain(Color(0.95, 0.12, 0.1), 1.0)
	var post := plain(Color(0.35, 0.36, 0.4))
	for way: float in [-1.0, 1.0]:
		var stand := _piece(BoxMesh.new(), post, Vector3(way * (_HALF - 0.6), _TALL * 0.5 + 0.5, along))
		(stand.mesh as BoxMesh).size = Vector3(1.2, _TALL + 1.0, 1.8)
		var bulb := SphereMesh.new()
		bulb.radius = 0.8
		bulb.height = 1.6
		_piece(bulb, gate.lamp, Vector3(way * (_HALF - 0.9), _TALL + 1.6, along))
	var beam := plain(Color(1.0, 0.2, 0.16), 1.5)
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for row: int in 8:
		var line := CylinderMesh.new()
		line.top_radius = 0.14
		line.bottom_radius = 0.14
		line.height = _HALF * 2.0 - 2.0
		line.radial_segments = 8
		_piece(line, beam, Vector3(0.0, 0.8 + row * 1.5, 0.0), gate.root).rotation.z = PI * 0.5
	gate.body = StaticBody3D.new()
	gate.body.collision_layer = 1
	gate.body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(_HALF * 2.0, _HIGH, 0.8)
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = _HIGH * 0.5
	gate.body.add_child(shape)
	gate.root.add_child(gate.body)
	_gates.append(gate)


func _run(_delta: float, _toon_body: CharacterBody3D, _free: bool) -> void:
	var piece := int(get_parent().get_meta("piece", 0))
	var marks := TRIPS.marks()
	for index: int in _gates.size():
		var gate := _gates[index]
		if gate.open or str(marks.get("laser:%d:%d" % [piece, index + 1], "")) != "won":
			continue
		gate.open = true
		gate.root.visible = false
		gate.body.queue_free()
		gate.lamp.albedo_color = Color(0.2, 0.9, 0.3)
		gate.lamp.emission = gate.lamp.albedo_color
		if not _first:
			_sound(_OFF, gate.root.position + Vector3.UP * 4.0)
	_first = false


## A tripped field: it takes some Laff, and the Toon tries again from in front of it.
func tripped(id: int) -> void:
	var toon := _body()
	if toon == null:
		return
	_hurt(HARM, "laser", 0.5)
	toon.velocity = Vector3.ZERO
	toon.global_position = to_global(Vector3(0.0, 0.3, _FIRST - (id - 1) * _EACH + 5.0))
