extends RefCounted

## Whether a toon is touching a Cog. The Cog's own model is the hitbox: legs,
## suit, arms, hands and head, in the pose they are drawn in right now. A Pencil
## Pusher is slim and a Corporate Raider is wide, so one circle never fit both.

## How far a toon's body reaches from its middle. The capsule that walks past
## walls is slimmer than the toon that is drawn.
const TOON_WIDE := 0.65
const TOON_TALL := 3.0
## No Cog reaches this far from its feet, so anything beyond is skipped.
const _FAR := 9.0
## A longer move in one frame is a teleport, not a walk.
const _LEAP := 8.0
const _STEP := 0.4
## Half the width of the hips, as a share of the height. A toon bumps into a tall
## Cog there instead of walking between its legs.
const _HIPS := 0.1
const _FLUNKY_TALL := 4.88
## Long triangles get extra points this far apart, so the skin has no holes.
const _GRAIN := 0.45
## Hung on the suit, but not part of its body.
const _EXTRAS: PackedStringArray = ["LoseActor", "HealthLight", "Propeller", "PropellerSound"]


## from is where the toon stood last frame. A slow frame must not let a running
## toon skip over a thin Cog.
static func touches(cog: Node3D, from: Vector3, to: Vector3, tall: float = TOON_TALL) -> bool:
	if cog == null or not cog.is_inside_tree():
		return false
	var feet := cog.global_position
	if Vector2(to.x - feet.x, to.z - feet.z).length() > _FAR:
		return false
	var into := Transform3D(Basis(Vector3.UP, cog.global_rotation.y), feet).affine_inverse()
	var last := into * to
	var first := into * from
	if first.distance_to(last) > _LEAP:
		first = last
	var spots := PackedVector3Array()
	var count := maxi(ceili(first.distance_to(last) / _STEP), 1)
	for index in count:
		spots.append(first.lerp(last, float(index + 1) / float(count)))
	if _meets_hips(cog, spots, tall):
		return true
	return _meets(cog, into, spots, tall)


static func _meets_hips(cog: Node3D, spots: PackedVector3Array, tall: float) -> bool:
	var known: Variant = cog.get("height")
	var high := (float(known) if known is float else _FLUNKY_TALL) * cog.global_transform.basis.get_scale().y
	for spot in spots:
		if spot.y <= high and spot.y + tall >= 0.0 and Vector2(spot.x, spot.z).length() <= high * _HIPS + TOON_WIDE:
			return true
	return false


static func _meets(node: Node, into: Transform3D, spots: PackedVector3Array, tall: float) -> bool:
	for child in node.get_children():
		if _EXTRAS.has(String(child.name)):
			continue
		if child is Node3D and not (child as Node3D).visible:
			continue
		var part := child as MeshInstance3D
		if part != null and part.mesh != null and _meets_part(part, into, spots, tall):
			return true
		if _meets(child, into, spots, tall):
			return true
	return false


static func _meets_part(part: MeshInstance3D, into: Transform3D, spots: PackedVector3Array, tall: float) -> bool:
	var place := into * part.global_transform
	var box := place * part.mesh.get_aabb()
	var near := PackedVector3Array()
	for spot in spots:
		if spot.y > box.end.y or spot.y + tall < box.position.y:
			continue
		var gap := Vector2(maxf(maxf(box.position.x - spot.x, spot.x - box.end.x), 0.0), maxf(maxf(box.position.z - spot.z, spot.z - box.end.z), 0.0))
		if gap.length() <= TOON_WIDE:
			near.append(spot)
	if near.is_empty():
		return false
	# The box around both arms is mostly air, so the last word is the skin itself.
	for point in _skin(part.mesh):
		var at := place * point
		for spot in near:
			if at.y < spot.y or at.y > spot.y + tall:
				continue
			if Vector2(at.x - spot.x, at.z - spot.z).length_squared() <= TOON_WIDE * TOON_WIDE:
				return true
	return false


## Every pose is a mesh the Cogs share, so its points are only read once.
static func _skin(mesh: Mesh) -> PackedVector3Array:
	if mesh.has_meta(&"touch_skin"):
		return mesh.get_meta(&"touch_skin")
	var faces := mesh.get_faces()
	var seen: Dictionary = {}
	var kept := PackedVector3Array()
	for corner in faces.size():
		var here := faces[corner]
		var next := faces[corner + 1 if corner % 3 < 2 else corner - 2]
		var parts := maxi(ceili(here.distance_to(next) / _GRAIN), 1)
		for part in parts:
			var point := here.lerp(next, float(part) / float(parts)).snappedf(0.02)
			if not seen.has(point):
				seen[point] = true
				kept.append(point)
	mesh.set_meta(&"touch_skin", kept)
	return kept
