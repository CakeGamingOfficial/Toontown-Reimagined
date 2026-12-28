extends StaticBody3D

## A doorway toons walk through has nothing solid in it, so the camera used to go
## in behind a toon who had just come out. Only the camera feels this, and only
## from the side the toon comes out on.

const LAYER := 1 << 19

var outward := Vector3.FORWARD


## Covers what `piece` draws. `out` is the way toons come out of it.
static func cover(piece: MeshInstance3D, holder: Node, out: Vector3) -> void:
	if piece == null or piece.mesh == null or holder.has_node("CameraWall_" + String(piece.name)):
		return
	var wall: StaticBody3D = load("res://scenes/playgrounds/camera_wall.gd").new()
	wall.name = "CameraWall_" + String(piece.name)
	wall.collision_layer = LAYER
	wall.collision_mask = 0
	wall.outward = Vector3(out.x, 0.0, out.z).normalized()
	var box := piece.global_transform * piece.get_aabb()
	var shape := BoxShape3D.new()
	shape.size = box.size.max(Vector3.ONE * 0.2)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	wall.add_child(solid)
	holder.add_child(wall)
	wall.global_transform = Transform3D(Basis.IDENTITY, box.get_center())


## The same walls as `solid`, stopping the camera from both sides.
static func copy(solid: StaticBody3D) -> void:
	var from := solid.get_child(0) as CollisionShape3D if solid.get_child_count() > 0 else null
	if from == null or not from.shape is ConcavePolygonShape3D or solid.has_node("CameraWall"):
		return
	var wall: StaticBody3D = load("res://scenes/playgrounds/camera_wall.gd").new()
	wall.name = "CameraWall"
	wall.collision_layer = LAYER
	wall.collision_mask = 0
	wall.outward = Vector3.ZERO
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces((from.shape as ConcavePolygonShape3D).get_faces())
	shape.backface_collision = true
	var held := CollisionShape3D.new()
	held.shape = shape
	held.transform = from.transform
	wall.add_child(held)
	solid.add_child(wall)


## The nearest one between the toon and `way`, or INF.
static func reach(space: PhysicsDirectSpaceState3D, from: Vector3, way: Vector3) -> float:
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way, LAYER))
	if hit.is_empty():
		return INF
	var wall := hit["collider"] as Node3D
	var out: Vector3 = wall.get("outward")
	if (from - wall.global_position).dot(out) < 0.0:
		return INF
	return from.distance_to(hit["position"] as Vector3)
