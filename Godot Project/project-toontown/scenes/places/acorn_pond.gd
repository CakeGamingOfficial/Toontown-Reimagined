extends RefCounted

## The fishing spot in Acorn Acres, on the wide part of the creek in front of the golf
## tunnel. The water was already there. This adds the piers, the fisherman's spot
## and his things. tools/build_acorn_pond.py makes the models.

const _PIER := preload("res://assets/neighborhoods/acorn_acres/fishing_pier.glb")
const _TACKLE := preload("res://assets/neighborhoods/acorn_acres/fishing_tackle.glb")
const _SHORES := preload("res://scenes/playgrounds/fishing_shore_data.gd")
const _UPRIGHT := Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0))
const _FILE := "acorn_acres.tscn"
## Where the fisherman stands and which way he looks, toward the golf tunnel.
const _FISHER := Vector3(-98.5, 20.02, -4.2)
const _FISHER_TURN := 90.0
const _TACKLE_AT := Vector3(-97.4, 20.0, 1.6)


static func place(host: Node3D) -> void:
	if host == null or host.has_node("fishing_pond"):
		return
	# fishing_spots.gd hangs the fish on this. It lies the way the original ponds do.
	var pond := Node3D.new()
	pond.name = "fishing_pond"
	pond.basis = _UPRIGHT
	host.add_child(pond)
	var info: Dictionary = _SHORES.SHORES[_FILE]
	for row: Array in info["spots"]:
		_pier(host, Vector3(float(row[0]), float(row[1]), float(row[2])), float(row[3]))
	var stand := Node3D.new()
	stand.name = "npc_fisherman_origin_0"
	stand.transform = Transform3D(_UPRIGHT.rotated(Vector3.UP, deg_to_rad(_FISHER_TURN)), _FISHER)
	host.add_child(stand)
	var tackle := _TACKLE.instantiate() as Node3D
	tackle.name = "FishingTackle"
	host.add_child(tackle)
	tackle.position = _TACKLE_AT
	tackle.rotation_degrees.y = -90.0
	var solid := _solid(tackle)
	_box(solid, Vector3(2.0, 2.4, 2.0), Vector3(4.1, 1.2, 0.0))
	_box(solid, Vector3(2.0, 1.3, 1.7), Vector3(6.65, 0.65, 0.0))
	_box(solid, Vector3(6.6, 6.0, 0.7), Vector3(0.0, 3.0, -1.65))


static func _pier(host: Node3D, at: Vector3, heading: float) -> void:
	var pier := _PIER.instantiate() as Node3D
	pier.name = "AcornPier"
	host.add_child(pier, true)
	pier.position = at
	pier.rotation_degrees.y = heading
	var solid := _solid(pier)
	var hull := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for side: float in [-2.6, 2.6]:
		points.append(Vector3(side, 0.0, -3.1))
		points.append(Vector3(side, 0.0, 8.0))
		points.append(Vector3(side, -0.75, 11.0))
		points.append(Vector3(side, -0.75, -3.1))
	hull.points = points
	var deck := CollisionShape3D.new()
	deck.shape = hull
	solid.add_child(deck)
	# The log across the end and the rope down each side.
	_box(solid, Vector3(5.8, 1.6, 0.5), Vector3(0.0, 0.8, -2.75))
	for side: float in [-2.8, 2.8]:
		_box(solid, Vector3(0.4, 1.6, 10.4), Vector3(side, 0.8, 2.4))


static func _solid(holder: Node3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Solid"
	body.collision_layer = 1
	body.collision_mask = 0
	holder.add_child(body)
	return body


static func _box(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = at
	body.add_child(node)
