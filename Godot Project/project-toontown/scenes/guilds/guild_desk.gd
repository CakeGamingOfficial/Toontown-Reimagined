extends Node3D

## The Guild Desk. Quill Signwell starts a guild for a Toon with enough jellybeans, and Patty
## Perks will sell guild upgrades. The desk is the owner's model.

const _DESK := preload("res://assets/guilds/guild_desk.glb")
const _TOON := preload("res://scenes/guilds/guild_toon.gd")
const _NAME := "GuildDesk"
## How wide the desk is, and how far its middle is above its feet for each step of that.
const _WIDE := 6.2
const _FEET := 0.3543
const _LONG := 0.965
const _STEP := 0.6
## By scene file: where the desk stands, and the way it faces. 0 is toward +Z.
const _SPOTS: Dictionary = {
	"toon_hall.tscn": [Vector3(29.0, 0.0, 1.0), -90.0],
}


static func place(host: Node) -> void:
	if host == null or Engine.is_editor_hint() or host.get_node_or_null(_NAME) != null:
		return
	var spot: Array = _SPOTS.get(host.scene_file_path.get_file(), [])
	if spot.is_empty():
		return
	var desk := (load("res://scenes/guilds/guild_desk.gd") as GDScript).new() as Node3D
	desk.name = _NAME
	host.add_child(desk)
	desk.global_position = spot[0] as Vector3
	desk.rotation_degrees.y = float(spot[1])
	desk.call("_build", host)


func _build(host: Node) -> void:
	var look := _DESK.instantiate() as Node3D
	look.scale = Vector3.ONE * (_WIDE / _LONG)
	add_child(look)
	look.position.y = _FEET * _WIDE / _LONG
	for item: Node in look.find_children("*", "MeshInstance3D", true, false):
		(item as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var body := StaticBody3D.new()
	body.name = "DeskSolid"
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(_WIDE, 3.4, 3.0)
	shape.shape = box
	shape.position.y = 1.7
	body.add_child(shape)
	add_child(body)
	# A step, so Quill can see over the desk.
	var step := MeshInstance3D.new()
	var block := BoxMesh.new()
	block.size = Vector3(2.6, _STEP, 1.8)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.72, 0.13, 0.12)
	block.material = paint
	step.mesh = block
	step.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(step)
	step.position = Vector3(0.0, _STEP * 0.5, -2.7)
	_stand(host, "Quill Signwell", _TOON.FOUNDER, Vector3(0.0, _STEP, -2.7))
	_stand(host, "Patty Perks", _TOON.PERKS, Vector3(5.4, 0.0, 0.4))


func _stand(host: Node, called: String, job: int, at: Vector3) -> void:
	var toon := _TOON.new() as StaticBody3D
	toon.name = called.replace(" ", "")
	toon.set_meta("host", host)
	add_child(toon)
	toon.position = at
	toon.call("work", called, job, global_rotation_degrees.y + 180.0)
