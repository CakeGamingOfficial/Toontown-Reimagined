extends "res://scenes/cog_hq/new_room.gd"

## The third D.A. Office's own room: a practice courtroom, with a row of Cogs on each
## side of it. The door is under the judge's bench, and it opens once both are beaten.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -124.0))
const SPACE: Array = [[-54.0, 0.0, -124.0, 54.0, 46.0, 0.0]]
const HINT := "Two rows of Cogs! Pick which side to face first."
const ROWS := 2

const _HALF := 54.0
const _HIGH := 46.0
## Where the two rows stand. Each faces the aisle.
const _SIDES: Array = [[Vector3(-34.0, 0.0, -66.0), Vector3(34.0, 0.0, -66.0)], [Vector3(-34.0, 0.0, -84.0), Vector3(34.0, 0.0, -52.0)]]


static func cogs(which: int) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for side: int in 2:
		var middle: Vector3 = _SIDES[which][side]
		for index: int in 4:
			rows.append({"parent": 0, "pos": [middle.x, 0.0, middle.z + (index - 1.5) * 4.0], "yaw": -90.0 if side == 0 else 90.0, "skeleton": int(index == 1 or index == 2), "boss": 0, "cell": side, "hidden": false})
	return rows


func _build() -> void:
	_skin("wall", "res://assets/cog_hq/offices/hd/hall_0_2.png", 14.0, Color(1.75, 1.6, 1.5))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_15.png", 14.0, Color(1.1, 1.05, 1.0))
	_skin("wood", "res://assets/cog_hq/offices/hd/hall_0_2.png", 7.0, Color(1.15, 1.0, 0.95))
	_skin("rug", "res://assets/cog_hq/offices/hd/room_101_2.png", 8.0, Color(0.95, 0.28, 0.25))
	_skin("stone", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 10.0, Color(1.35, 1.32, 1.25))
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
		# Tall stone pillars along the sides.
		for spot: float in [-16.0, -44.0, -92.0]:
			_block("stone", Vector3(5.0, _HIGH, 5.0), Vector3(way * (_HALF - 2.5), _HIGH * 0.5, spot))
			_block("wood", Vector3(6.4, 2.0, 6.4), Vector3(way * (_HALF - 3.0), 1.0, spot))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, -0.5, long * 0.5))
	_block("rug", Vector3(12.0, 0.05, -long - 2.0), Vector3(0.0, 0.03, long * 0.5), false)
	for spot: float in [-22.0, -62.0, -100.0]:
		_lamp(Vector3(-20.0, _HIGH - 1.0, spot))
		_lamp(Vector3(20.0, _HIGH - 1.0, spot))
	_build_benches()
	_build_judge()


## Rows of seats for the people watching, and the rail in front of them.
func _build_benches() -> void:
	for way: float in [-1.0, 1.0]:
		for row: int in 2:
			var along := -12.0 - row * 9.0
			_block("wood", Vector3(26.0, 1.0, 4.0), Vector3(way * 25.0, 2.2, along))
			_block("wood", Vector3(26.0, 5.0, 0.8), Vector3(way * 25.0, 2.5, along + 2.0))
			for end: float in [-12.6, 12.6]:
				_block("wood", Vector3(0.8, 3.4, 4.4), Vector3(way * 25.0 + end, 1.7, along))
		_block("wood", Vector3(36.0, 0.8, 1.2), Vector3(way * 28.0, 4.0, -31.0))
		_block("wood", Vector3(36.0, 0.8, 1.0), Vector3(way * 28.0, 0.4, -31.0))
		for post: int in 10:
			_block("wood", Vector3(0.7, 3.4, 0.7), Vector3(way * (11.0 + post * 3.8), 1.9, -31.0), false)
		_solid(Vector3(36.0, 4.0, 1.0), Vector3(way * 28.0, 2.0, -31.0))


## The bench goes over the doorway, with a giant scale and gavel on it.
func _build_judge() -> void:
	var gold := plain(Color(0.9, 0.7, 0.26))
	gold.roughness = 0.45
	var front := WAY_OUT.origin.z + 9.0
	for way: float in [-1.0, 1.0]:
		_block("wood", Vector3(16.0, 20.0, 9.0), Vector3(way * 16.5, 10.0, front - 4.5))
		_block("stone", Vector3(17.0, 1.4, 10.0), Vector3(way * 16.5, 20.7, front - 4.5))
		_block("wood", Vector3(15.0, 11.0, 8.0), Vector3(way * 33.0, 5.5, front - 5.0))
		_block("stone", Vector3(16.0, 1.2, 9.0), Vector3(way * 33.0, 11.6, front - 5.0))
	_block("wood", Vector3(17.0, 4.6, 9.0), Vector3(0.0, 17.7, front - 4.5))
	_block("stone", Vector3(17.0, 1.4, 10.6), Vector3(0.0, 20.7, front - 4.5))
	var at := Vector3(0.0, 21.4, front - 5.0)
	_rod(gold, at + Vector3.UP * 6.0, Vector3(0.9, 12.0, 0.9))
	_rod(gold, at + Vector3.UP * 0.5, Vector3(5.0, 1.0, 5.0))
	_rod(gold, at + Vector3.UP * 11.6, Vector3(17.0, 0.7, 0.7))
	for way: float in [-1.0, 1.0]:
		for lean: float in [-1.0, 1.0]:
			_rod(gold, at + Vector3(way * 8.0 + lean * 1.2, 8.8, 0.0), Vector3(0.18, 5.8, 0.18)).rotation.z = lean * 0.42
		var pan := CylinderMesh.new()
		pan.top_radius = 3.2
		pan.bottom_radius = 1.6
		pan.height = 1.0
		_piece(pan, gold, at + Vector3(way * 8.0, 5.8, 0.0))
	var head := CylinderMesh.new()
	head.top_radius = 1.6
	head.bottom_radius = 1.6
	head.height = 5.0
	var wood := plain(Color(0.45, 0.24, 0.13))
	var gavel := _piece(head, wood, Vector3(18.0, 23.0, front - 3.0))
	gavel.rotation = Vector3(0.0, 0.5, PI * 0.5)
	var handle := CylinderMesh.new()
	handle.top_radius = 0.4
	handle.bottom_radius = 0.5
	handle.height = 7.0
	_piece(handle, wood, Vector3(20.0, 23.0, front - 6.2)).rotation = Vector3(PI * 0.5, 0.5, 0.0)
	_words("COURT IS IN SESSION", Vector3(0.0, 16.6, front + 0.1), 0.0, Vector2(15.0, 1.6), Color(1.0, 0.85, 0.4))
	# The two sides have a table each, out of the way of the battles.
	for way: float in [-1.0, 1.0]:
		var board := _piece(BoxMesh.new(), plain(Color(0.2, 0.21, 0.24)), Vector3(way * (_HALF - 0.4), 22.0, -66.0))
		(board.mesh as BoxMesh).size = Vector3(0.6, 6.0, 30.0)
		_words("PROSECUTION" if way < 0.0 else "MORE PROSECUTION", Vector3(way * (_HALF - 0.8), 20.8, -66.0), -way * 90.0, Vector2(27.0, 2.6), Color(1.0, 0.85, 0.4))


func _rod(paint: Material, at: Vector3, size: Vector3) -> MeshInstance3D:
	var rod := _piece(BoxMesh.new(), paint, at)
	(rod.mesh as BoxMesh).size = size
	return rod
