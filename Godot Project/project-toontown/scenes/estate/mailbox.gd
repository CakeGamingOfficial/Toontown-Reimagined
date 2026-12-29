extends Node3D

## DistributedMailbox. Each house keeps one mailbox at the original house-local
## spot. Clarabelle's orders wait here. The flag lies down when it is empty
## and stands out when a delivery is inside.

signal done

const _SCREEN := preload("res://scenes/estate/mailbox_screen.gd")
const _CLOSET := preload("res://scenes/catalog/catalog_closet.gd")
const _VISIT := preload("res://scenes/estate/estate_visit.gd")
const _BLUE := Color(0.18, 0.38, 0.82, 1.0)
const _RED := Color(0.86, 0.16, 0.14, 1.0)

## The Toon whose mail this is.
var seat := 0
var _flag: Node3D
var _look := 0.0
var _screen: CanvasLayer


func build() -> void:
	var packed := load("res://assets/interiors/estate/mailbox_house.glb") as PackedScene
	if packed == null:
		_build_stand_in()
		return
	var model := packed.instantiate()
	add_child(model)
	_flag = _find_named(model, "mailbox_flag")


func _build_stand_in() -> void:
	var post := _box(Vector3(0.22, 1.05, 0.22), Vector3(0.0, 0.52, 0.0), Color(0.45, 0.32, 0.18, 1.0))
	add_child(post)
	var body := _box(Vector3(0.85, 0.62, 0.55), Vector3(0.0, 1.15, 0.0), _BLUE)
	add_child(body)
	var door := _box(Vector3(0.7, 0.42, 0.06), Vector3(0.0, 1.12, 0.28), Color(0.12, 0.28, 0.7, 1.0))
	add_child(door)
	var flag := _box(Vector3(0.08, 0.42, 0.28), Vector3(0.0, 0.2, 0.0), _RED)
	var hinge := Node3D.new()
	hinge.name = "FlagHinge"
	hinge.position = Vector3(0.48, 1.35, 0.0)
	add_child(hinge)
	hinge.add_child(flag)
	_flag = flag


func _find_named(node: Node, wanted: String) -> Node3D:
	if String(node.name) == wanted and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find_named(child, wanted)
		if found != null:
			return found
	return null


func _process(delta: float) -> void:
	_look -= delta
	if _flag == null or _look > 0.0:
		return
	_look = 0.25
	var raised := _VISIT.mail_in(seat)
	_flag.rotation_degrees.x = 0.0 if raised else -70.0


func open_screen(parent: Node) -> void:
	if _screen != null and is_instance_valid(_screen):
		return
	_screen = _SCREEN.new()
	_screen.name = "MailboxScreen"
	_screen.connect("taken", _accept)
	_screen.connect("closed", _close)
	parent.add_child(_screen)


func _accept(include_rentals: bool) -> void:
	var style := ToonRoster.selected_style()
	if style != null:
		_CLOSET.take_mail(style, include_rentals)
	if include_rentals:
		_show_cannons()


func _show_cannons() -> void:
	var host: Node = self
	while host != null:
		if "estate_slot" in host:
			preload("res://scenes/estate/estate_cannon.gd").place(host)
			return
		host = host.get_parent()


func _close() -> void:
	_screen = null
	done.emit()


func _box(size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	mesh.mesh = shape
	mesh.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	mesh.material_override = mat
	return mesh
