extends "res://scenes/cog_hq/new_room.gd"

## The Body Factory's own room. Empty Cog bodies ride past on hooks. A few hang still in
## garment bags, and the ones that shake have Cogs inside. The bags fly off when a Toon
## comes close.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -124.0))
const SPACE: Array = [[-38.0, -1.0, -124.0, 38.0, 32.0, 0.0]]
const HINT := "Watch out! Some of those bags aren't empty!"
const ROWS := 1
## The number of the row of Cogs in factory_maker.gd, and where it stands in each version.
const CELL := 14
const STANDS: Array[Vector3] = [Vector3(0.0, 0.0, -84.0), Vector3(0.0, 0.0, -62.0)]

const _SUITS := preload("res://scenes/cogs/street_cog.gd")
const _WHOOSH := preload("res://assets/cog_hq/audio/CHQ_FACT_arms_retracting.ogg")

const _HALF := 38.0
const _HIGH := 30.0
const _APART := 9.5
const _RAIL := 15.0
const _NEAR := 19.0
## The moving racks by version: how far in, which way, and whose body it is.
const _RACKS: Array = [
	[[-20.0, 1.0, "tm"], [-36.0, -1.0, "ms"], [-52.0, 1.0, "gh"], [-68.0, -1.0, "mh"], [-106.0, 1.0, "tf"]],
	[[-20.0, -1.0, "ms"], [-36.0, 1.0, "tf"], [-84.0, -1.0, "tm"], [-98.0, 1.0, "mh"], [-112.0, -1.0, "gh"]],
]
## Bags with nobody in them.
const _DECOYS: Array = [
	[Vector2(-26.0, -84.0), Vector2(26.0, -84.0), Vector2(-20.0, -95.0), Vector2(20.0, -95.0)],
	[Vector2(-26.0, -62.0), Vector2(26.0, -62.0), Vector2(-20.0, -49.0), Vector2(20.0, -49.0)],
]


class Bag:
	var hang: Node3D
	var cog: Node3D
	var off := 0.0
	var late := 0.0


class Rack:
	var line: Node3D
	var way := 1.0


var _racks: Array[Rack] = []
var _bags: Array[Bag] = []
var _cloth: StandardMaterial3D
var _steel: StandardMaterial3D
var _open := false
var _first := true


func _build() -> void:
	_steel = plain(Color(0.42, 0.44, 0.48))
	_cloth = plain(Color(0.3, 0.27, 0.42))
	_skin("wall", "res://assets/cog_hq/hd/sellbot_factory_57.png", 9.0, Color(1.45, 1.45, 1.5))
	_skin("floor", "res://assets/cog_hq/hd/bossbot_ceo_20.png", 12.0)
	var long := WAY_OUT.origin.z
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, -0.5))
	_door_wall("wall", _HALF * 2.0, _HIGH, Vector3(0.0, 0.0, long + 0.5))
	for way: float in [-1.0, 1.0]:
		_block("wall", Vector3(1.0, _HIGH, -long), Vector3(way * (_HALF + 0.5), _HIGH * 0.5, long * 0.5))
	_block("wall", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, _HIGH + 0.5, long * 0.5))
	_block("floor", Vector3(_HALF * 2.0, 1.0, -long), Vector3(0.0, -0.5, long * 0.5))
	for spot: float in [-12.0, -44.0, -76.0, -108.0]:
		_lamp(Vector3(0.0, _HIGH - 1.0, spot), Vector3(26.0, 0.4, 2.0))
	for spec: Array in _RACKS[version]:
		_add_rack(spec[0], spec[1], spec[2])
	for spot: Vector2 in _DECOYS[version]:
		_add_bag(Vector3(spot.x, 0.0, spot.y), null)


func _bar(size: Vector3, at: Vector3, paint: Material, onto: Node3D = null) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	return _piece(box, paint, at, onto)


func _add_rack(deep: float, way: float, code: String) -> void:
	_bar(Vector3(_HALF * 2.0, 0.5, 0.7), Vector3(0.0, _RAIL, deep), plain(Color(0.86, 0.66, 0.2)))
	var dark := plain(Color(0.05, 0.05, 0.07))
	for side: float in [-1.0, 1.0]:
		_bar(Vector3(0.3, _RAIL + 1.0, 7.0), Vector3(side * (_HALF - 0.1), (_RAIL + 1.0) * 0.5, deep), dark)
		_bar(Vector3(0.5, _HIGH - _RAIL, 0.5), Vector3(side * 18.0, (_HIGH + _RAIL) * 0.5, deep), _steel)
	var rack := Rack.new()
	rack.way = way
	rack.line = Node3D.new()
	add_child(rack.line)
	rack.line.position.z = deep
	_racks.append(rack)
	var spots: Array[Transform3D] = []
	var count := ceili(_HALF / _APART)
	var parts := _empty_suit(code)
	var tall := 0.0
	for part: Array in parts:
		var box: AABB = (part[1] as Transform3D) * (part[0] as Mesh).get_aabb()
		tall = maxf(tall, box.end.y)
	var up := _RAIL - 2.4 - tall
	for index: int in range(-count, count + 1):
		spots.append(Transform3D(Basis(Vector3.UP, PI), Vector3(index * _APART, up, 0.0)))
	for part: Array in parts:
		_stamp(part[0], part[2], spots, part[1], rack.line)
	var hook := CylinderMesh.new()
	hook.top_radius = 0.18
	hook.bottom_radius = 0.18
	hook.height = 2.8
	var spread := BoxMesh.new()
	spread.size = Vector3(3.2, 0.35, 0.35)
	_stamp(hook, _steel, spots, Transform3D(Basis.IDENTITY, Vector3(0.0, tall + 1.2, 0.0)), rack.line)
	_stamp(spread, _steel, spots, Transform3D(Basis.IDENTITY, Vector3(0.0, tall - 0.1, 0.0)), rack.line)


static func _stamp(mesh: Mesh, paint: Material, spots: Array[Transform3D], own: Transform3D, onto: Node3D) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for index: int in spots.size():
		many.set_instance_transform(index, spots[index] * own)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	if paint != null:
		shown.material_override = paint
	onto.add_child(shown)


## A Cog's body with no head on it: each part's mesh, its place and its paint.
func _empty_suit(code: String) -> Array[Array]:
	var parts: Array[Array] = []
	var row: Dictionary = {}
	for cog: Dictionary in CogCatalog.cog_rows():
		if String(cog.get("code", "")) == code:
			row = cog
	if row.is_empty():
		return parts
	var actor := _SUITS.new() as Node3D
	add_child(actor)
	actor.call("present", row, {})
	var into := actor.global_transform.affine_inverse()
	for mesh: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null or not mesh.is_visible_in_tree() or _on_head(mesh, actor):
			continue
		parts.append([mesh.mesh, into * mesh.global_transform, _faded(mesh)])
	actor.free()
	return parts


static func _on_head(mesh: Node, actor: Node) -> bool:
	var node := mesh
	while node != null and node != actor:
		if String(node.name).to_lower().contains("head"):
			return true
		node = node.get_parent()
	return false


## The same picture on a plain paint, a little gray, so it looks like nobody's home.
static func _faded(mesh: MeshInstance3D) -> StandardMaterial3D:
	var paint := plain(Color(0.78, 0.78, 0.82))
	var worn := mesh.get_active_material(0)
	if worn is ShaderMaterial:
		paint.albedo_texture = (worn as ShaderMaterial).get_shader_parameter("albedo_texture") as Texture2D
	elif worn is BaseMaterial3D:
		paint.albedo_texture = (worn as BaseMaterial3D).albedo_texture
	return paint


## A long bag on a hanger. The zipper faces the way in.
func _add_bag(at: Vector3, cog: Node3D) -> void:
	var bag := Bag.new()
	bag.cog = cog
	bag.late = _bags.size() * 0.37
	bag.hang = Node3D.new()
	add_child(bag.hang)
	bag.hang.position = at + Vector3.UP * _RAIL
	_bar(Vector3(4.4, 10.4, 3.4), Vector3(0.0, -9.6, 0.0), _cloth, bag.hang)
	var shoulders := PrismMesh.new()
	shoulders.size = Vector3(4.4, 1.8, 3.4)
	_piece(shoulders, _cloth, Vector3(0.0, -3.5, 0.0), bag.hang)
	_bar(Vector3(0.25, 9.6, 0.1), Vector3(0.0, -9.4, 1.73), plain(Color(0.9, 0.76, 0.3)), bag.hang)
	_bar(Vector3(0.6, 0.9, 0.2), Vector3(0.0, -4.9, 1.78), plain(Color(0.9, 0.76, 0.3)), bag.hang)
	_bar(Vector3(0.25, 2.8, 0.25), Vector3(0.0, -1.4, 0.0), _steel, bag.hang)
	_bags.append(bag)


func _run(delta: float, toon: CharacterBody3D, _free: bool) -> void:
	for rack: Rack in _racks:
		rack.line.position.x = fposmod(clock() * 2.6 * rack.way, _APART)
	_bag_cogs()
	var fighting := false
	for bag: Bag in _bags:
		if bag.cog != null and is_instance_valid(bag.cog):
			fighting = fighting or bool(bag.cog.get_meta("in_fight", false))
	if not _open:
		var near := toon != null and _here(toon) and Vector2(toon.global_position.x - to_global(STANDS[version]).x, toon.global_position.z - to_global(STANDS[version]).z).length() < _NEAR
		if fighting or near or bool(_read("open", false)):
			_open = true
			if near:
				_write("open", true)
			if not _first:
				_sound(_WHOOSH, STANDS[version] + Vector3.UP * 8.0)
	for bag: Bag in _bags:
		if bag.cog == null and not bag.hang.has_meta("cog"):
			continue
		var there := bag.cog != null and is_instance_valid(bag.cog)
		if there:
			bag.cog.set_meta("undercover", not _open)
		if _open:
			bag.off = 1.0 if _first else minf(bag.off + delta * 1.8, 1.0)
			bag.hang.position.y = _RAIL + 16.0 * bag.off * bag.off
			bag.hang.visible = bag.off < 1.0
		else:
			var beat := fposmod(clock() + bag.late, 2.4)
			bag.hang.rotation.z = sin(beat * 26.0) * 0.07 * (1.0 - beat / 0.8) if beat < 0.8 else 0.0
	_first = _first and _bags.size() <= (_DECOYS[version] as Array).size()


## Hangs a bag over each Cog of the row, once they are here.
func _bag_cogs() -> void:
	if _bags.size() > (_DECOYS[version] as Array).size() or get_tree().current_scene == null:
		return
	var suits := get_tree().current_scene.get_node_or_null("StreetSuits")
	if suits == null:
		return
	for cog: Node in suits.get_children():
		if cog is Node3D and int(cog.get_meta("cell", -1)) == CELL and not cog.is_queued_for_deletion():
			var at := to_local((cog as Node3D).global_position)
			_add_bag(Vector3(at.x, 0.0, at.z), cog as Node3D)
			_bags[-1].hang.set_meta("cog", true)
