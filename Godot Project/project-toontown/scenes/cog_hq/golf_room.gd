extends "res://scenes/cog_hq/new_room.gd"

## What the new Golf Course rooms share: the mowed lawn, the hedges around it, and the
## stone posts at both doors.

const _PICTURES := "res://assets/cog_hq/new_rooms/"
const _FRINGE := "res://assets/cog_hq/hd/bossbot_country_club_11.png"
const _STONE := "res://assets/cog_hq/courses/hd/hall_0_2.png"
const _MUD := "res://assets/cog_hq/courses/hd/hall_0_7.png"
const _HEDGE := "res://assets/cog_hq/courses/hd/hall_0_10.png"
const _GATE := 12.4


## The looks every one of these rooms uses.
func _lawn(tint := Color.WHITE, hedge := Color(1.9, 2.3, 1.6)) -> void:
	_skin("grass", _PICTURES + "mowed_grass.png", 24.0, tint)
	_skin("stone", _STONE, 8.0, Color(1.25, 1.25, 1.25) * tint)
	_skin("hedge", _HEDGE, 12.0, hedge * tint)


## Hedges along both sides and both ends, with a ragged top, and the posts at the doors.
func _hedges(half: float, long: float, high: float) -> void:
	_door_wall("hedge", half * 2.0, high, Vector3(0.0, 0.0, -0.5))
	_door_wall("hedge", half * 2.0, high, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("hedge", Vector3(1.0, high, -long), Vector3(way * (half + 0.5), high * 0.5, long * 0.5))
		_ragged(Vector3(way * half, high, long * 0.5), -way * 90.0, -long)
	_ragged(Vector3(0.0, high, -1.0), 180.0, half * 2.0)
	_ragged(Vector3(0.0, high, long + 1.0), 0.0, half * 2.0)
	_posts(-1.6)
	_posts(long + 1.6)
	# The old hallway starts a step late.
	for way: float in [-1.0, 1.0]:
		_block("stone", Vector3(1.5, _GATE, 5.0), Vector3(way * (DOOR + 1.5) * 0.5, _GATE * 0.5, long - 2.5))


func _ragged(at: Vector3, yaw: float, wide: float) -> void:
	var paint := (_skins["hedge"] as StandardMaterial3D).duplicate() as StandardMaterial3D
	paint.albedo_texture = load(_FRINGE) as Texture2D
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.uv1_scale = Vector3(wide / 12.0, 1.0, 1.0)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var card := QuadMesh.new()
	card.size = Vector2(wide, 12.0)
	_piece(card, paint, at + Vector3.UP * 5.8).rotation.y = deg_to_rad(yaw)


func _posts(z: float) -> void:
	for way: float in [-1.0, 1.0]:
		_block("stone", Vector3(3.6, 17.0, 3.2), Vector3(way * (DOOR + 3.6) * 0.5, 8.5, z))
		_ball(Vector3(way * (DOOR + 3.6) * 0.5, 19.0, z), 2.3, plain(Color(0.78, 0.78, 0.8)))
	_block("stone", Vector3(DOOR, 2.6, 3.0), Vector3(0.0, 15.6, z))


func _ball(at: Vector3, big: float, paint: Material, onto: Node3D = null) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = big
	ball.height = big * 2.0
	ball.radial_segments = 20
	ball.rings = 10
	return _piece(ball, paint, at, onto)


func _drum(at: Vector3, top: float, bottom: float, high: float, paint: Material, sides := 20, onto: Node3D = null) -> MeshInstance3D:
	var drum := CylinderMesh.new()
	drum.top_radius = top
	drum.bottom_radius = bottom
	drum.height = high
	drum.radial_segments = sides
	return _piece(drum, paint, at, onto)


## A bar or a board.
func _box(at: Vector3, size: Vector3, paint: Material, onto: Node3D = null) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _piece(box, paint, at, onto)


## A round putting green with a hole and its flag.
func _hole(at: Vector3, wide: float, flag: Color, number: String, tint := Color.WHITE) -> void:
	_drum(at + Vector3.UP * 0.02, wide, wide, 0.04, plain(Color(0.62, 0.86, 0.36) * tint), 32)
	_drum(at + Vector3.UP * 0.03, 0.8, 0.8, 0.05, plain(Color(0.05, 0.06, 0.05)))
	_drum(at + Vector3.UP * 5.0, 0.13, 0.13, 10.0, plain(Color(0.95, 0.95, 0.92)), 8)
	_box(at + Vector3(1.8, 8.8, 0.0), Vector3(3.5, 2.3, 0.1), plain(flag))
	_words(number, at + Vector3(1.8, 8.0, 0.08), 0.0, Vector2(2.6, 1.6), Color.WHITE)


## Everyone in the group in this room, where the room sees them.
func _everyone(toon: CharacterBody3D) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	if toon != null:
		spots.append(to_local(toon.global_position))
	for friend: ToonActor in TRIPS.others(get_tree().current_scene):
		if friend.is_visible_in_tree():
			spots.append(to_local(friend.global_position))
	return spots
