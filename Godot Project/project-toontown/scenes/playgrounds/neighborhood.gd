@tool
extends Node3D

## Shared presentation for a playground or street exported from DNA.
## Streets of one playground pass the same sky_kind, so they share its sky.
## A zones_path turns on the original visgroup stash for that street.

const TOONTOWN_SKY := preload("res://scenes/sky/toontown_sky.gd")
const _DAY := preload("res://scenes/sky/day_cycle.gd")
const _SNOW := preload("res://scenes/playgrounds/brrrgh_snow.gd")
const _FIREWORK_SHOW := preload("res://scenes/effects/firework_show.gd")
const _HOLIDAYS := preload("res://scenes/shticker/calendar_holidays.gd")
const _DRESSING := preload("res://scenes/playgrounds/holiday_dressing.gd")
const _BACKDROP := preload("res://scenes/sky/cog_backdrop.gdshader")
const _DOORS := preload("res://scenes/interiors/house_door.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
const MUSIC_VOLUME := 0.8

@export var music_path := ""
@export var sky_kind := "tt"
@export var zones_path := ""
# Pick a Toon slot that owns this estate. -1 keeps every house lot.
@export var estate_slot := -1

var _view := preload("res://scenes/streets/street_view.gd").new()
var _billboards: Array[Dictionary] = []
var _day: Node
var _snow: Node


func _ready() -> void:
	TOONTOWN_SKY.ensure(self, sky_kind)
	_view.open(self, zones_path)
	_view.show_all()
	_view.follow(_view_camera())
	_prepare_cog_sky()
	if Engine.is_editor_hint():
		return
	preload("res://scenes/estate/estate_visit.gd").arrive(scene_file_path)
	# The farm link has to exist before collision and before the toon looks for a shaft.
	preload("res://scenes/places/farm_link.gd").place(self)
	_ensure_playground_toon()
	_day = _DAY.new()
	_day.name = "DayCycle"
	add_child(_day)
	if sky_kind == "br":
		_snow = _SNOW.new()
		_snow.name = "BrrrghSnow"
		add_child(_snow)
	if scene_file_path.ends_with("cashbot_trainyard.tscn"):
		preload("res://scenes/cog_hq/cashbot_trains.gd").place(self)
	if scene_file_path.ends_with("bossbot_country_club.tscn"):
		preload("res://scenes/cog_hq/bossbot_karts.gd").place(self)
	preload("res://scenes/cog_hq/bossbot_doors.gd").place(self)
	preload("res://scenes/cog_hq/lawbot_doors.gd").place(self)
	preload("res://scenes/cog_hq/sellbot_hq_doors.gd").place(self)
	if estate_slot >= 0:
		_keep_estate_house(estate_slot)
		preload("res://scenes/estate/estate_house.gd").place(self, estate_slot)
		_DOORS.ensure_exterior(self, estate_slot)
		var house := _DOORS.find_house(self, estate_slot)
		if house != null:
			_DOORS.seal(house)
	elif _PLACES.is_house(scene_file_path):
		_DOORS.seal(self)
	_ready_music()
	_ready_billboards()
	preload("res://scenes/places/tunnel_links.gd").name_hq_exits(self)
	preload("res://scenes/cog_hq/sellbot_signs.gd").place(self)
	if preload("res://scenes/interiors/shop_door.gd").street_zone(scene_file_path) != 0:
		preload("res://scenes/interiors/shop_door.gd").prepare(self)
	preload("res://scenes/playgrounds/playground_collision.gd").finish(self, false)
	preload("res://scenes/playgrounds/classic_roam.gd").place(self)
	if scene_file_path.ends_with("daisy_gardens.tscn"):
		preload("res://scenes/playgrounds/playground_butterflies.gd").place(self)
		preload("res://scenes/playgrounds/playground_flower.gd").place(self)
	if estate_slot >= 0 and not _PLACES.is_house(scene_file_path):
		preload("res://scenes/estate/garden_plots.gd").place(self, estate_slot)
		preload("res://scenes/estate/estate_yard.gd").place(self, estate_slot)
		preload("res://scenes/estate/estate_cannon.gd").place(self)
	if scene_file_path.ends_with("party_grounds.tscn"):
		preload("res://scenes/parties/toon_party.gd").place_grounds(self)
	preload("res://scenes/playgrounds/fishing_spots.gd").place(self)
	if scene_file_path.get_file().begins_with("toon_estate"):
		preload("res://scenes/estate/fish_bucket.gd").place(self)
	preload("res://scenes/playgrounds/picnic_tables.gd").place(self)
	if scene_file_path.ends_with("goofy_speedway.tscn"):
		preload("res://scenes/racing/speedway_racing.gd").place(self)
	preload("res://scenes/parties/toon_party.gd").place_gate(self)
	preload("res://scenes/playgrounds/party_people.gd").place(self)
	_ready_playground_treasures()
	_attach_returning_toon()
	preload("res://scenes/cog_hq/factory_rooms.gd").place(self)
	preload("res://scenes/streets/street_buildings.gd").attach(self)
	preload("res://scenes/streets/street_suits.gd").attach(self)
	preload("res://scenes/battle/street_fight.gd").attach(self)
	_view.refresh()


func _keep_estate_house(slot: int) -> void:
	# EstateLoader.loadHouses builds six lots. A toon's own estate keeps the
	# lot at HouseGlobals.houseDrops[slot] and leaves the others empty.
	var kept := "esHouse_%d" % clampi(slot, 0, 5)
	var extra: Array[Node] = []
	_collect_other_houses(self, kept, extra)
	for house in extra:
		house.free()


func _collect_other_houses(node: Node, kept: String, extra: Array[Node]) -> void:
	for child in node.get_children():
		if str(child.name).begins_with("esHouse_") and str(child.name) != kept:
			extra.append(child)
		else:
			_collect_other_houses(child, kept, extra)


func _ready_playground_treasures() -> void:
	var file := scene_file_path.get_file()
	var playground := ""
	if file == "daisy_gardens.tscn":
		playground = "dg"
	elif file == "minnies_melodyland.tscn":
		playground = "mm"
	elif file == "the_burrrgh.tscn":
		playground = "br"
	elif file == "donalds_dreamland.tscn":
		playground = "dl"
	elif file == "funny_farm.tscn":
		playground = "ff"
	elif file == "acorn_oaks.tscn":
		playground = "aa"
	if playground == "":
		return
	preload("res://scenes/playgrounds/playground_treasures.gd").attach(self, playground)


func _ensure_playground_toon() -> void:
	var places := preload("res://scenes/places/hood_places.gd")
	var hood := places.hood_for_scene(scene_file_path)
	if hood == 0 and not scene_file_path.is_empty():
		hood = places.hood_for_file(scene_file_path.get_file())
	if hood != 0 and places.is_playground(hood):
		preload("res://scenes/playgrounds/playground_toon.gd").attach(self)


func _attach_returning_toon() -> void:
	var places := preload("res://scenes/places/hood_places.gd")
	var toon := preload("res://scenes/playgrounds/playground_toon.gd")
	var factory := preload("res://scenes/cog_hq/factory_elevator.gd")
	factory.place(self)
	preload("res://scenes/cog_hq/mint_elevator.gd").place(self)
	preload("res://scenes/cog_hq/mint_floor.gd").place(self)
	preload("res://scenes/cog_hq/factory_cogs.gd").place(self)
	preload("res://scenes/cog_hq/mint_cogs.gd").place(self)
	preload("res://scenes/cog_hq/mint_props.gd").place(self)
	preload("res://scenes/cog_hq/office_floor.gd").place(self)
	preload("res://scenes/cog_hq/office_elevator.gd").place(self)
	preload("res://scenes/cog_hq/office_cogs.gd").place(self)
	preload("res://scenes/cog_hq/office_puzzles.gd").place(self)
	preload("res://scenes/cog_hq/course_floor.gd").place(self)
	preload("res://scenes/cog_hq/course_kart.gd").place(self)
	preload("res://scenes/cog_hq/course_cogs.gd").place(self)
	preload("res://scenes/cog_hq/course_puzzles.gd").place(self)
	preload("res://scenes/cog_hq/protobot_ride.gd").place(self)
	preload("res://scenes/cog_hq/protobot_lift.gd").place(self)
	preload("res://scenes/cog_hq/protobot_hall_cogs.gd").place(self)
	preload("res://scenes/cog_hq/boss_gate.gd").place(self)
	preload("res://scenes/cog_hq/dept_boss.gd").place(self)
	# Opening a boss room on its own is the elevator arrival. Otherwise the
	# free-fly camera plays the introduction and nobody is in the car.
	var boss_file := scene_file_path.get_file()
	if boss_file in ["sellbot_vp.tscn", "cashbot_cfo.tscn", "lawbot_cj.tscn", "bossbot_ceo.tscn"]:
		var gate := preload("res://scenes/cog_hq/boss_gate.gd")
		if String(gate.trip) == "" and not toon.expects_avatar():
			gate.trip = "in"
	elif boss_file == "protobot_crd.tscn" and not toon.expects_avatar():
		preload("res://scenes/cog_hq/protobot_place.gd").trip = "boss in"
	# A playground always has someone to walk. A street does too when a door,
	# a tunnel, or a factory car is bringing them back.
	var hood := places.hood_for_scene(scene_file_path)
	if hood == 0 and not scene_file_path.is_empty():
		hood = places.hood_for_file(scene_file_path.get_file())
	var playground := hood != 0 and places.is_playground(hood)
	if hood == 0 and not playground and not toon.expects_avatar():
		return
	if not playground:
		toon.attach(self)


func _process(_delta: float) -> void:
	TOONTOWN_SKY.ensure(self, sky_kind)
	var camera := _view_camera()
	_follow_cog_sky(camera)
	if _view.follow(camera):
		var toon := get_node_or_null("PlaygroundToon")
		if toon != null and toon.has_method("plant_feet"):
			toon.call("plant_feet")
	if Engine.is_editor_hint():
		return
	_process_billboards(camera)
	_watch_fireworks()
	if _DRESSING.follow(self):
		_ready_billboards()
	if _day != null and _day.has_method("follow"):
		_day.call("follow", self)
	if _snow != null and camera != null and _snow.has_method("follow"):
		_snow.call("follow", camera)


func show_fireworks(show_name: String, at: int = -1, delay: float = 0.0) -> void:
	_FIREWORK_SHOW.present(self, show_name, at, delay)


func _watch_fireworks() -> void:
	_FIREWORK_SHOW.follow(self)
	_watch_holiday_show()


func _watch_holiday_show() -> void:
	var file := scene_file_path.get_file()
	if file != "toontown_central.tscn" and file != "donalds_dock.tscn" and file != "daisy_gardens.tscn" and file != "minnies_melodyland.tscn" and file != "the_burrrgh.tscn" and file != "donalds_dreamland.tscn" and file != "goofy_speedway.tscn" and file != "acorn_acres.tscn" and file != "acorn_oaks.tscn":
		return
	var show := ""
	if _HOLIDAYS.running(2):
		show = "newyear"
	elif _HOLIDAYS.running(1):
		show = "summer"
	if show == "":
		return
	if String(get_meta("holiday_show", "")) == show or get_node_or_null("FireworkShow") != null:
		return
	set_meta("holiday_show", show)
	_FIREWORK_SHOW.present(self, show)


func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		TOONTOWN_SKY.restore_imported(self)
		_view.show_all()
		var cog_sky := get_node_or_null("CogSky") as Node3D
		if cog_sky:
			cog_sky.position = Vector3.ZERO


func _prepare_cog_sky() -> void:
	var cog_sky := get_node_or_null("CogSky") as Node3D
	if cog_sky == null:
		return
	# LawbotHQ.load hides the shared backdrop. The plaza model has its own sky,
	# and the shared one hangs above the sunken floor, so the courtyard looks
	# up into the underside of it.
	if scene_file_path.get_file().begins_with("lawbot"):
		cog_sky.visible = false
		return
	# SellbotHQ.load scales the backdrop by 2. At 1, the hill ring sits inside
	# the courtyard and travels with the camera.
	var place := scene_file_path.get_file()
	if place.begins_with("sellbot") or place.begins_with("protobot"):
		cog_sky.scale = Vector3.ONE * 2.0
	_push_backdrop(cog_sky)


func _push_backdrop(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh := node as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if mesh.mesh != null:
			for surface in mesh.mesh.get_surface_count():
				var source := mesh.get_active_material(surface)
				mesh.set_surface_override_material(surface, _backdrop_material(source))
	for child in node.get_children():
		_push_backdrop(child)


func _backdrop_material(source: Material) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = _BACKDROP
	var tint := Color.WHITE
	var cutoff := 0.0
	var tex: Texture2D = null
	if source is BaseMaterial3D:
		var base := source as BaseMaterial3D
		tex = base.albedo_texture
		tint = base.albedo_color
		if base.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			cutoff = base.alpha_scissor_threshold
	mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("albedo_color", tint)
	mat.set_shader_parameter("alpha_scissor", cutoff)
	return mat


func _follow_cog_sky(camera: Camera3D) -> void:
	# Hood.startSky parents the backdrop to the camera, then CompassEffect
	# keeps its height and rotation in the world. It slides on the ground
	# plane only, and the shader keeps it behind the courtyard.
	var cog_sky := get_node_or_null("CogSky") as Node3D
	if cog_sky == null or camera == null or not cog_sky.visible:
		return
	var placed := cog_sky.global_position
	placed.x = camera.global_position.x
	placed.y = 0.0
	placed.z = camera.global_position.z
	cog_sky.global_position = placed


func _ready_music() -> void:
	if music_path.is_empty():
		return
	var stream := ToonAudio.stream(music_path) as AudioStreamOggVorbis
	if stream == null:
		return
	stream.loop = true
	var player := ToonAudio.music_player()
	player.name = "NeighborhoodMusic"
	player.stream = stream
	player.volume_db = linear_to_db(MUSIC_VOLUME)
	add_child(player)
	player.play()


func zone_visible_at(at: Vector3) -> bool:
	var rooms := get_node_or_null("FactoryRooms")
	if rooms != null:
		return bool(rooms.call("visible_at", at))
	return _view.visible_at(at)


func _view_camera() -> Camera3D:
	if Engine.is_editor_hint():
		var editor := Engine.get_singleton("EditorInterface")
		if editor == null:
			return null
		var viewport := editor.call("get_editor_viewport_3d", 0) as Viewport
		if viewport == null:
			return null
		return viewport.get_camera_3d()
	var game_view := get_viewport()
	if game_view == null:
		return null
	return game_view.get_camera_3d()


func _ready_billboards() -> void:
	_billboards.clear()
	_collect_billboards(self)


func _collect_billboards(node: Node) -> void:
	if node is Node3D and (node as Node3D).visible and (node.is_in_group("tt_billboard") or str(node.name).contains("__billboard")):
		_billboards.append({"node": node, "rest": (node as Node3D).global_transform.basis})
		if node is MeshInstance3D:
			_show_both_sides(node as MeshInstance3D)
	for child in node.get_children():
		_collect_billboards(child)


func _process_billboards(camera: Camera3D) -> void:
	if camera == null:
		return
	for item in _billboards:
		# A piece can be taken away after it was found, as when a house changes.
		if not is_instance_valid(item["node"]):
			continue
		var node := item["node"] as Node3D
		if node == null or not node.is_visible_in_tree():
			continue
		var rest := item["rest"] as Basis
		_yaw_toward(node, rest, camera.global_position)


func _yaw_toward(node: Node3D, rest: Basis, target: Vector3) -> void:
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
