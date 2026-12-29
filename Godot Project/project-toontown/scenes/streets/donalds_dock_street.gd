extends Node3D

## Donald's Dock street presentation the bind-pose export does not carry.
## The sky keeps the world's rotation and only follows the camera across the
## ground. Flat cards yaw to face the camera. Every street in the neighborhood
## loops the same street theme.

const _DRESSING := preload("res://scenes/playgrounds/holiday_dressing.gd")
const MUSIC_PATH := "res://assets/neighborhoods/donalds_dock/audio/DD_SZ.ogg"
const MUSIC_VOLUME := 0.8
## A camera higher than this is in a Cog building. Those rooms are 320 up.
const INDOORS_ABOVE := 200.0

var _sky: Node3D
var _sky_height := 0.0
var _air: Environment
var _haze := 1.0
var _billboards: Array[Dictionary] = []
var _view := preload("res://scenes/streets/street_view.gd").new()


func _ready() -> void:
	_ready_music()
	_ready_sky()
	_ready_fog()
	_ready_billboards()
	_close_hq_doors(self)
	preload("res://scenes/interiors/shop_door.gd").prepare(self)
	_view.open(self, "res://assets/neighborhoods/donalds_dock/streets/%s_zones.json" % scene_file_path.get_file().get_basename())
	preload("res://scenes/playgrounds/playground_collision.gd").finish(self, false)
	preload("res://scenes/playgrounds/fishing_spots.gd").place(self)
	if preload("res://scenes/playgrounds/playground_toon.gd").expects_avatar():
		preload("res://scenes/playgrounds/playground_toon.gd").attach(self)
	preload("res://scenes/streets/street_buildings.gd").attach(self)
	preload("res://scenes/streets/street_suits.gd").attach(self)
	preload("res://scenes/battle/street_fight.gd").attach(self)
	_view.refresh()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	_view.follow(camera)
	_process_sky(camera)
	_process_billboards(camera)
	# Decorations bring trees of their own that turn to face the camera.
	if _DRESSING.follow(self):
		_ready_billboards()


func _ready_music() -> void:
	# Street.enter loops TownLoader.music at 0.8. Donald's Dock streets all
	# use DD_SZ ("Donald's Dock Street").
	var stream := ToonAudio.stream(MUSIC_PATH) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	var player := ToonAudio.music_player()
	player.name = "StreetMusic"
	player.stream = stream
	player.volume_db = linear_to_db(MUSIC_VOLUME)
	add_child(player)
	player.play()


func _ready_sky() -> void:
	_sky = _find_exact(self, "DDSky") as Node3D
	if _sky:
		_sky_height = _sky.global_position.y
		# The dome lives in one block. Leaving it there hides the sky whenever
		# that block is stashed.
		if _sky.get_parent() != self:
			var keep := _sky.global_transform
			_sky.reparent(self)
			_sky.global_transform = keep
		_sky.visible = true


func _process_sky(camera: Camera3D) -> void:
	# CompassEffect PRot|PZ: the dome follows the camera across the street
	# but keeps the world's rotation and height.
	if camera == null:
		return
	var place := camera.global_position
	# The rooms of the Cog buildings hang high over the street, right in the top of the
	# dome. DDStreet.exit clears the sky and the fog for them.
	var indoors := place.y > INDOORS_ABOVE
	if _sky:
		_sky.visible = not indoors
		_sky.global_position = Vector3(place.x, _sky_height, place.z)
	if _air != null:
		var haze := 0.0 if indoors else _haze
		if _air.fog_density != haze:
			_air.fog_density = haze


func _ready_fog() -> void:
	var world := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world == null or world.environment == null:
		return
	# A copy, so leaving from inside a building cannot leave the street without its fog.
	_air = world.environment.duplicate() as Environment
	world.environment = _air
	_haze = _air.fog_density


func _ready_billboards() -> void:
	_billboards.clear()
	_collect_billboards(self)


func _collect_billboards(node: Node) -> void:
	if node is Node3D and (node.is_in_group("tt_billboard") or String(node.name).contains("__billboard")):
		_billboards.append({"node": node, "rest": (node as Node3D).global_transform.basis})
		if node is MeshInstance3D:
			_show_both_sides(node as MeshInstance3D)
	for child in node.get_children():
		_collect_billboards(child)


func _process_billboards(camera: Camera3D) -> void:
	if camera == null:
		return
	for item in _billboards:
		var node := item["node"] as Node3D
		if node == null or not is_instance_valid(node) or not node.is_visible_in_tree():
			continue
		var rest := item["rest"] as Basis
		_yaw_toward(node, rest, camera.global_position)


func _yaw_toward(node: Node3D, rest: Basis, target: Vector3) -> void:
	# The card is flat along local Y, and the visible winding faces -Y.
	var face := Vector3(-rest.y.x, 0.0, -rest.y.z)
	var to_target := target - node.global_position
	to_target.y = 0.0
	if face.length() < 0.0001 or to_target.length() < 0.0001:
		return
	var angle := face.signed_angle_to(to_target, Vector3.UP)
	if absf(angle_difference(float(node.get_meta(&"billboard_yaw", 999.0)), angle)) < 0.02:
		return
	node.set_meta(&"billboard_yaw", angle)
	var turned := node.global_transform
	turned.basis = rest.rotated(Vector3.UP, angle)
	node.global_transform = turned


func _show_both_sides(mesh_instance: MeshInstance3D) -> void:
	var mesh := mesh_instance.mesh
	if mesh == null:
		return
	for surface in mesh.get_surface_count():
		var material := mesh.surface_get_material(surface)
		if material is StandardMaterial3D:
			var standard := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
			standard.cull_mode = BaseMaterial3D.CULL_DISABLED
			mesh.surface_set_material(surface, standard)


func _close_hq_doors(node: Node) -> void:
	# The slabs are stored facing into the hull. Closed, they match the door
	# origin and the black frame holes stay hidden.
	var the_name := String(node.name)
	if the_name.begins_with("doorFrameHole"):
		node.visible = false
	elif (the_name.begins_with("leftDoor_") or the_name.begins_with("rightDoor_")) and node is Node3D:
		var index := the_name.get_slice("_", the_name.get_slice_count("_") - 1)
		var origin := _find_exact(self, "door_origin_" + index) as Node3D
		if origin:
			var placed := (node as Node3D).global_transform
			placed.basis = origin.global_transform.basis
			(node as Node3D).global_transform = placed
	for child in node.get_children():
		_close_hq_doors(child)


func zone_visible_at(at: Vector3) -> bool:
	return _view.visible_at(at)


func _find_exact(node: Node, wanted: String) -> Node:
	if String(node.name) == wanted:
		return node
	for child in node.get_children():
		var found := _find_exact(child, wanted)
		if found:
			return found
	return null
