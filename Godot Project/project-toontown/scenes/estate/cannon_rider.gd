extends RefCounted

## A Toon using an estate cannon: the head out of the barrel, the flight and the landing.
## The player and the Toons who live on the estate both go through here.

const _SHADOW := "res://assets/neighborhoods/toontown_central/props/drop_shadow.png"
## toonHead.setPosHpr(0, 6, 0, 0, -45, 0), in the barrel's own space.
const _MOUTH := Vector3(0.0, 6.0, 0.0)
const _HEAD_PITCH := -45.0
## __hitGround. Head down, legs still running.
const _CRASH_PITCH := -135.0

var actor: ToonActor
var _tall := 3.0
var _head := Vector3(0.0, 0.0, 2.5)
var _size := 1.0
var _hidden: Array[MeshInstance3D] = []
var _clip := ""
var _shadow: MeshInstance3D


func _init(toon: ToonActor, tall: float) -> void:
	actor = toon
	_tall = tall
	_size = toon.transform.basis.get_scale().x
	var look := toon.find_child("head_look", true, false) as Node3D
	if look != null:
		_head = toon.to_local(look.global_position)


## Where the head sits when the barrel is where it is now.
static func mouth(barrel: Node3D) -> Vector3:
	return barrel.global_transform * _MOUTH


## The body is inside the cannon, so only the head shows.
func in_barrel(barrel: Node3D) -> void:
	_pose("", 0.0)
	var look := actor.find_child("head_look", true, false)
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh.visible and (look == null or not look.is_ancestor_of(mesh)):
			mesh.visible = false
			_hidden.append(mesh)
	var tip := Basis(Vector3.RIGHT, deg_to_rad(_HEAD_PITCH))
	var basis := (barrel.global_basis.orthonormalized() * tip).scaled(Vector3.ONE * _size)
	actor.global_transform = Transform3D(basis, mouth(barrel) - basis * _head)


## Lying along the way they fly. climb is how steeply, in degrees.
func fly(at: Vector3, heading: float, climb: float, time: float, ground: float) -> void:
	_show_body()
	_pose("swim", fposmod(time, maxf(actor.action_length("swim"), 0.1)))
	_lie(at, heading, climb - 90.0, _tall * 0.5)
	_cast_shadow(at, ground)


## Knocked off course: 'lose', frame 110, spinning.
func tumble(at: Vector3, heading: float, pitch: float) -> void:
	_show_body()
	_pose("lose", 110.0 / 24.0)
	_lie(at, heading, pitch, _tall * 0.5)
	_hide_shadow()


func crash(at: Vector3, heading: float, time: float) -> void:
	_show_body()
	_hide_shadow()
	_pose("run", fposmod(time * 2.0, maxf(actor.action_length("run"), 0.1)))
	_lie(at + Vector3.UP * _tall / 3.0, heading, _CRASH_PITCH, 0.0)


## Back on their feet, and everything as it was.
func let_go(heading: float) -> void:
	_show_body()
	_pose("", 0.0)
	_hide_shadow()
	if _shadow != null:
		_shadow.queue_free()
		_shadow = null
	if is_instance_valid(actor):
		_lie(actor.global_position, heading, 0.0, 0.0)


func _lie(at: Vector3, heading: float, pitch: float, lift: float) -> void:
	var basis := Basis(Vector3.UP, deg_to_rad(heading)) * Basis(Vector3.RIGHT, deg_to_rad(pitch - 90.0))
	actor.global_transform = Transform3D(basis.scaled(Vector3.ONE * _size), at - basis.z * lift)


func _pose(clip: String, time: float) -> void:
	if not is_instance_valid(actor):
		return
	if clip != _clip:
		if _clip != "":
			actor.end_action(_clip)
		_clip = clip
	if clip != "":
		actor.pose_action(clip, time)


func _show_body() -> void:
	for mesh in _hidden:
		if is_instance_valid(mesh):
			mesh.visible = true
	_hidden.clear()


## Their own shadow is tied to their feet, so the one on the ground is another.
func _cast_shadow(at: Vector3, ground: float) -> void:
	if _shadow == null:
		_shadow = MeshInstance3D.new()
		var card := PlaneMesh.new()
		card.size = Vector2.ONE * 3.2
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(_SHADOW) as Texture2D
		paint.albedo_color = Color(0.0, 0.0, 0.0, 0.5)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		card.material = paint
		_shadow.mesh = card
		_shadow.top_level = true
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		actor.get_parent().add_child(_shadow)
	_shadow.visible = true
	_shadow.global_position = Vector3(at.x, ground + 0.08, at.z)


func _hide_shadow() -> void:
	if _shadow != null:
		_shadow.visible = false
