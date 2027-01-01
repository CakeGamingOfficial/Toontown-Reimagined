extends RefCounted

## The framed Cog from the front of a Field Office. It hangs in the penthouse, and in the house of
## any Toon who bought it from a Sprocket Ranger.

const PAINTING := "res://assets/buildings/field_office/field_painting_mover.glb"
const PORTRAITS: Dictionary[String, String] = {
	"s": "res://assets/buildings/field_office/field_office_s_portrait.png",
	"l": "res://assets/buildings/field_office/field_office_l_portrait.png",
	"m": "res://assets/buildings/field_office/field_office_m_portrait.png",
	"c": "res://assets/buildings/field_office/field_office_c_portrait.png",
	"p": "res://assets/buildings/field_office/field_office_p_portrait.png",
}
## Where the picture sits on the painting's sheet, and how wide the canvas is for its height.
const _CANVAS := Rect2(0.56, 0.53, 0.27, 0.44)
const _CANVAS_SHAPE := 0.625
## The size in a house. The frame is thinner there, or it would stick out a whole foot.
const _HOUSE_SIZE := Vector3(0.36, 0.36, 0.15)

## Two of the same portrait share their paint for as long as one of them is there.
static var _paints: Dictionary[String, WeakRef] = {}


## What hang() and framed() read, for whoever wants to read it ahead of time.
static func files(track: String) -> Array[String]:
	var found: Array[String] = [PAINTING]
	if PORTRAITS.has(track):
		found.append(PORTRAITS[track])
	return found


## The picture on the canvas is one corner of a sheet, so the new one is stretched to fill that
## same corner.
static func hang(painting: Node3D, track: String) -> void:
	if not PORTRAITS.has(track):
		return
	for found: Node in painting.find_children("painting*", "MeshInstance3D", true, false):
		var frame := found as MeshInstance3D
		if frame.mesh == null or frame.mesh.get_surface_count() < 2:
			continue
		var paint := _paint(track, frame.get_active_material(1) as StandardMaterial3D)
		if paint != null:
			frame.set_surface_override_material(1, paint)


static func _paint(track: String, canvas: StandardMaterial3D) -> StandardMaterial3D:
	var kept: Variant = _paints[track].get_ref() if _paints.has(track) else null
	if kept is StandardMaterial3D:
		return kept
	var art := load(PORTRAITS[track]) as Texture2D
	if art == null or canvas == null:
		return null
	var copy := canvas.duplicate() as StandardMaterial3D
	copy.albedo_texture = art
	var across := minf(_CANVAS_SHAPE / (float(art.get_width()) / float(art.get_height())), 1.0)
	copy.uv1_scale = Vector3(across / _CANVAS.size.x, 1.0 / _CANVAS.size.y, 1.0)
	copy.uv1_offset = Vector3((1.0 - across) * 0.5 - _CANVAS.position.x * across / _CANVAS.size.x, -_CANVAS.position.y / _CANVAS.size.y, 0.0)
	_paints[track] = weakref(copy)
	return copy


## A portrait for the wall of a house. The wide shadow behind it is taken away and not hidden,
## since the house measures hidden parts too.
static func framed(track: String) -> Node3D:
	var packed := load(PAINTING) as PackedScene
	if packed == null:
		return null
	var painting := packed.instantiate() as Node3D
	painting.scale = _HOUSE_SIZE
	for part: Node in painting.find_children("shadow*", "MeshInstance3D", true, false):
		part.get_parent().remove_child(part)
		part.free()
	hang(painting, track)
	return painting
