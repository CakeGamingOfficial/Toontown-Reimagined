extends Node3D

## Everything that moves on the Branch Manager's deck: the leaves that keep falling, his chair,
## which turns around much too slowly, the tree his saw cuts down, and the stumps that are left.
## It also draws the yellow note on a helper. The rules of the fight are in middle_manager.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## gag_movie.gd moves the tree and the saw while one of his moves plays.

const _MANAGE := preload("res://scenes/battle/middle_manager.gd")
const _PLACES := preload("res://scenes/buildings/boss_places.gd")
const PROPS := "res://assets/buildings/boss/branch_%s.glb"
const _SAWS := "res://assets/buildings/boss/branch_saw.ogg"
## His scene: when the chair starts to turn, when it has come around, and when he is up.
const _TURNS := 3.0
const _TURNED := 7.9
const _UP := 10.2
## How far he is over the bottom of the chair, and how far in front of its middle.
const _CUSHION := Vector2(0.5, 3.35)
## The trees stand beside the line of Cogs, one side after the other.
const _TREE_OUT := 11.5
const _TREE_AHEAD := 4.5
const TREE_SIZE := 1.25
## Where the saw bites, over the floor.
const _BITE := 1.7
## A tree closer to the camera than this is not shown.
const _CLEAR := 8.5

var _leaves: CPUParticles3D
var _chair: Node3D
var _tree: Node3D
var _saw: Node3D
var _stumps: Array[Node3D] = []
var _age := 0.0
var _spin := 0.0
## Which tree is up, or 0. busy is true while gag_movie.gd moves things.
var _up := 0
## How many trees have come down.
var _done := 0
var busy := false
var _middle := Vector3.ZERO
var _ahead := Vector3.BACK


func _ready() -> void:
	add_to_group("timber_show")
	_leaves = _shower(90)
	_leaves.lifetime = 11.0
	_leaves.preprocess = 11.0
	_leaves.emission_box_extents = Vector3(32.0, 0.5, 34.0)
	_leaves.position.y = 26.0
	_leaves.initial_velocity_min = 1.9
	_leaves.initial_velocity_max = 2.8
	add_child(_leaves)
	_leaves.emitting = true
	_chair = _prop("chair")
	_chair.position = _PLACES.CHAIR
	_chair.visible = true
	_tree = _prop("timber")
	_saw = _prop("saw")
	for _side: int in 2:
		_stumps.append(_prop("stump"))


func _prop(prop: String) -> Node3D:
	var node := (load(PROPS % prop) as PackedScene).instantiate() as Node3D
	node.visible = false
	add_child(node)
	return node


func watch(fight: Dictionary, delta: float) -> void:
	_age += delta
	var boss := _MANAGE.manager(fight)
	if boss.is_empty():
		if String(fight.get("state", "")) != "movie":
			_put_away()
	else:
		_find_line(fight)
		if String(fight.get("state", "")) != "movie" and not busy:
			_up = int(boss.get("cuts", 0)) if bool(boss.get("cutting", false)) and int(boss.get("count", 0)) == 1 else 0
			_done = int(boss.get("cuts", 0)) - (1 if _up > 0 else 0)
		if not busy:
			for index: int in _stumps.size():
				_show_stump(index, _done)
	if not busy:
		_tree.visible = _up > 0
		_saw.visible = _up > 0
		if _up > 0:
			stand_tree(_up, 1.0)
			# It is in no hurry until the round is over.
			cut_at(_up, sin(_age * 3.4))
			_tree.visible = not _in_the_way(tree_spot(_up))
			_saw.visible = _tree.visible
	if not _chair.has_meta("scene"):
		_spin = lerpf(_spin, 0.0, minf(delta * 0.8, 1.0))
		_chair.rotation.y = _chair_faces() + _spin


## Where the two sides stand now, so the tree can fall from the one to the other.
func _find_line(fight: Dictionary) -> void:
	var cogs := _mean(fight.get("cogs", []))
	var toons := _mean(fight.get("toons", []))
	if cogs == Vector3.INF or toons == Vector3.INF or cogs.distance_to(toons) < 1.0:
		return
	_middle = cogs
	_ahead = Vector3(toons.x - cogs.x, 0.0, toons.z - cogs.z).normalized()


func _mean(rows: Array) -> Vector3:
	var sum := Vector3.ZERO
	var count := 0
	for row: Dictionary in rows:
		var slot: Array = row.get("slot", [])
		if slot.size() == 3 and int(row.get("hp", 0)) > 0:
			sum += Vector3(slot[0], slot[1], slot[2])
			count += 1
	return sum / float(count) if count > 0 else Vector3.INF


## Some of the battle cameras stand right where the trees do.
func _in_the_way(spot: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and (camera.global_position - spot).slide(Vector3.UP).length() < _CLEAR


func _put_away() -> void:
	_up = 0
	_done = 0
	busy = false
	for stump: Node3D in _stumps:
		stump.visible = false


# The chair

func _chair_faces() -> float:
	return deg_to_rad(_PLACES.CHAIR_FACES) + PI


## Where he sits at this moment of his scene: [the spot, his turn], or nothing once he is up.
func seat(elapsed: float) -> Array:
	if elapsed >= _UP:
		if _chair.has_meta("scene"):
			_chair.remove_meta("scene")
			# It goes on without him for a bit.
			_spin = -0.9
		return []
	_chair.set_meta("scene", true)
	var turn := clampf((elapsed - _TURNS) / (_TURNED - _TURNS), 0.0, 1.0)
	# It sticks a few times on the way.
	var faces := _chair_faces() + PI * (1.0 - turn) + sin(turn * TAU * 3.0) * 0.09
	_chair.rotation.y = faces
	var ahead := Vector3(sin(faces), 0.0, cos(faces))
	return [to_global(_PLACES.CHAIR + ahead * _CUSHION.y) + Vector3.UP * _CUSHION.x, faces + PI]


func chair() -> Node3D:
	return _chair


# The tree and the saw

func tree_spot(cuts: int) -> Vector3:
	var side := _ahead.cross(Vector3.UP) * (1.0 if cuts % 2 == 1 else -1.0)
	return _middle + side * _TREE_OUT + _ahead * _TREE_AHEAD


func stand_tree(cuts: int, grown: float) -> void:
	_tree.visible = grown > 0.01
	_tree.global_transform = Transform3D(Basis(Vector3.UP, cuts * 1.3).scaled(Vector3(1.0, maxf(grown, 0.01), 1.0) * TREE_SIZE), tree_spot(cuts))


## fallen is 0 for a tree that stands and 1 for one on the ground.
func tip_tree(cuts: int, fallen: float, toward: Vector3) -> void:
	var from := tree_spot(cuts)
	var way := Vector3(toward.x - from.x, 0.0, toward.z - from.z).normalized()
	var axis := Vector3.UP.cross(way).normalized()
	_tree.visible = true
	_tree.global_transform = Transform3D((Basis(axis, fallen * PI * 0.5) * Basis(Vector3.UP, cuts * 1.3)).scaled(Vector3.ONE * TREE_SIZE), from + Vector3.UP * lerpf(0.0, 1.4, fallen))


## The saw lies flat against the trunk and goes back and forth. push is from -1 to 1.
func saw_place(cuts: int, push: float) -> Transform3D:
	var from := tree_spot(cuts)
	var side := (_middle - from).slide(Vector3.UP).normalized()
	# The blade is the saw's own Y, and it points across the front of the trunk.
	var up := side.cross(Vector3.UP).normalized()
	var turn := Basis(Vector3.UP.cross(up) * -1.0, up, Vector3.UP)
	turn = turn.orthonormalized()
	if turn.determinant() < 0.0:
		turn.x = -turn.x
	return Transform3D(turn.scaled(Vector3.ONE * 1.25), from + side * 1.6 + Vector3.UP * _BITE - up * (2.6 + push * 0.9))


func cut_at(cuts: int, push: float) -> void:
	_saw.visible = true
	_saw.global_transform = saw_place(cuts, push)


func saw() -> Node3D:
	return _saw


func tree() -> Node3D:
	return _tree


func set_up(cuts: int) -> void:
	_up = cuts


func stump(cuts: int) -> void:
	_done = cuts
	_show_stump(cuts % 2, cuts)


## A stump stays on each side where a tree has been.
func _show_stump(index: int, done: int) -> void:
	var node := _stumps[index]
	var last := done if done % 2 == index else done - 1
	node.visible = last > 0 and not _in_the_way(tree_spot(last))
	if node.visible:
		node.global_transform = Transform3D(Basis(Vector3.UP, last * 1.7), tree_spot(last))


# Leaves

static func _leaf() -> Mesh:
	var scene := (load(PROPS % "leaf") as PackedScene).instantiate()
	var found: Mesh = null
	for part: Node in scene.find_children("*", "MeshInstance3D", true, false):
		found = (part as MeshInstance3D).mesh
		break
	scene.free()
	return found


static func _shower(count: int) -> CPUParticles3D:
	var leaves := CPUParticles3D.new()
	leaves.emitting = false
	leaves.amount = count
	leaves.mesh = _leaf()
	leaves.gravity = Vector3.ZERO
	leaves.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	leaves.direction = Vector3(0.2, -1.0, 0.1)
	leaves.spread = 16.0
	leaves.particle_flag_rotate_y = true
	leaves.angle_min = -180.0
	leaves.angle_max = 180.0
	leaves.angular_velocity_min = -120.0
	leaves.angular_velocity_max = 120.0
	leaves.scale_amount_min = 0.7
	leaves.scale_amount_max = 1.4
	leaves.hue_variation_min = -0.03
	leaves.hue_variation_max = 0.05
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return leaves


## Leaves fly up from this spot.
func burst(at: Vector3, count: int = 40, wide: float = 1.0) -> void:
	var leaves := _shower(count)
	leaves.one_shot = true
	leaves.lifetime = 1.5
	leaves.explosiveness = 0.95
	leaves.emission_box_extents = Vector3(wide, 0.4, wide)
	leaves.direction = Vector3.UP
	leaves.spread = 70.0
	leaves.initial_velocity_min = 5.0
	leaves.initial_velocity_max = 12.0
	leaves.gravity = Vector3(0.0, -11.0, 0.0)
	add_child(leaves)
	leaves.global_position = at
	leaves.emitting = true
	leaves.finished.connect(leaves.queue_free)


# The note

## The yellow note on a helper's chest. It drops off when it is not his job anymore.
static func note(cog: Node3D, on: bool, tall: float) -> void:
	if cog == null or bool(cog.get_meta("memo_note", false)) == on:
		return
	cog.set_meta("memo_note", on)
	var paper := cog.get_node_or_null("MemoNote") as Node3D
	if on:
		if paper == null:
			paper = (load(PROPS % "note") as PackedScene).instantiate() as Node3D
			paper.name = "MemoNote"
			cog.add_child(paper)
		paper.position = note_at(tall)
		paper.rotation = Vector3(0.12, PI, 0.08)
		paper.scale = Vector3.ONE * 0.2
		var stick := paper.create_tween()
		stick.tween_property(paper, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	if paper == null:
		return
	paper.name = "OldNote"
	var fall := paper.create_tween()
	fall.set_parallel(true)
	fall.tween_property(paper, "position", paper.position + Vector3(1.4, -paper.position.y + 0.1, -1.6), 1.0).set_trans(Tween.TRANS_SINE)
	fall.tween_property(paper, "rotation", Vector3(-1.4, PI + 3.0, 0.6), 1.0)
	fall.chain().tween_interval(0.5)
	fall.chain().tween_callback(paper.queue_free)


## In the Cog's own axes. It looks along its -Z.
static func note_at(tall: float) -> Vector3:
	return Vector3(0.0, tall * 0.56, -tall * 0.2 - 0.35)


static func take(host: Node, prop: String, size: float) -> Node3D:
	var held := (load(PROPS % prop) as PackedScene).instantiate() as Node3D
	host.add_child(held)
	held.scale = Vector3.ONE * size
	held.set_meta("size", size)
	held.visible = false
	return held
