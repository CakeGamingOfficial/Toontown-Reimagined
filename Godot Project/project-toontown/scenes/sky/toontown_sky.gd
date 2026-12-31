@tool
extends Node3D

## Background sky for every neighborhood. Call ensure(self) from _ready.
## "tt" is the Toontown Central cloud sky. Daisy Gardens, Goofy Speedway,
## MiniGolf, and the Toontorial use that same sky, because the original game does.
## "ff" shares the Toon cloud textures and adds a warm farm horizon.
## The other kinds use that hood's own sky painting.
## Saving the scene puts the imported sky and the original environment back.

const GRADIENT := preload("res://assets/neighborhoods/toontown_central/toontown_central_117.png")
const CLOUDS := preload("res://assets/sky/ttc_cloud_layer.png")
const SKY_SHADER_PATH := "res://assets/neighborhoods/toontown_central/toontown_sky.gdshader"
const HOOD_SHADER_PATH := "res://scenes/sky/hood_sky.gdshader"

const SUN := preload("res://assets/sky/sun.png")
const MOON := preload("res://assets/sky/moon.png")

const PROFILES := {
	"mm": {
		"sky": "res://assets/sky/melodyland_sunset.png",
		"zenith": "res://assets/sky/melodyland_sunset.png",
		"repeats": 8.0,
		"crop": Vector4(0, 0, 1, 1),
		"zenith_mode": 0,
	},
	"br": {
		"sky": "res://assets/sky/brrrgh_sky_atlas.png",
		"zenith": "res://assets/neighborhoods/the_burrrgh/sky/sky_oc_blue2.png",
		"repeats": 6.0,
		"crop": Vector4(0.008, 0.008, 0.484, 0.484),
		"zenith_mode": 0,
	},
	"dl": {
		"sky": "res://assets/sky/dreamland_night_band.png",
		"zenith": "res://assets/sky/dreamland_star_cap.png",
		"repeats": 10.0,
		"crop": Vector4(0, 0, 1, 1),
		"zenith_mode": 1,
	},
}

var kind := "tt"
var _material: ShaderMaterial
var _hidden: Array[Node3D] = []
var _original_environment: Environment
var _night := 1.0
## What day_cycle.gd last asked for, kept in case the sky is painted again.
var _hour: Dictionary = {}
## True when an imported sky card may have joined the tree since the last scan.
var _rescan := true


static func ensure(host: Node, sky_kind: String = "tt") -> Node3D:
	# TTHood.spookySkyFile: on Halloween the cloud sky gives way to The Brrrgh's.
	if host.has_meta("halloween_night") and not PROFILES.has(sky_kind):
		sky_kind = "br"
	var existing := host.get_node_or_null("ToontownSky") as Node3D
	if existing:
		if existing.get("kind") != sky_kind:
			existing.set("kind", sky_kind)
			existing.set("_material", null)
		return existing
	var sky := (load("res://scenes/sky/toontown_sky.gd") as GDScript).new() as Node3D
	sky.name = "ToontownSky"
	sky.set("kind", sky_kind)
	host.add_child(sky)
	return sky


static func restore_imported(host: Node) -> void:
	var sky := host.get_node_or_null("ToontownSky")
	if sky and sky.has_method("_show_imported"):
		sky.call("_show_imported")


func _enter_tree() -> void:
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func _ready() -> void:
	_apply_sky()
	_collect_imported(get_parent())
	_hide_imported()


func _process(_delta: float) -> void:
	# The cloud scroll is TIME in the sky shader. Writing the uniform every
	# frame, with a realtime radiance map, rebuilt that cubemap on the CPU.
	_apply_sky()
	# A cog backdrop has no imported cloud cards. Scanning the factory for
	# them every frame walks every room that is still in the tree.
	if kind == "cog":
		return
	# Daisy Gardens and others have no cards at all. Looking again every frame
	# walked the whole playground, so only look after a card has been added.
	if _rescan and (_hidden.is_empty() or not is_instance_valid(_hidden[0])):
		_rescan = false
		_hidden.clear()
		_collect_imported(get_parent())
	_hide_imported()


func _notification(what: int) -> void:
	if what == NOTIFICATION_EDITOR_PRE_SAVE:
		_show_imported()


func _apply_sky() -> void:
	var world := _world()
	if world == null:
		return
	if _material == null:
		_material = _make_material()
		if kind != "cog":
			_material.set_shader_parameter("sun_tex", SUN)
			_material.set_shader_parameter("moon_tex", MOON)
		set_hour(_hour)
	var current := world.environment
	if current and current.sky and current.sky.sky_material == _material:
		return
	if _original_environment == null:
		_original_environment = current
	var environment := current.duplicate() if current else Environment.new()
	var sky := Sky.new()
	sky.sky_material = _material
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	world.environment = environment


func _make_material() -> ShaderMaterial:
	var shader := Shader.new()
	var material := ShaderMaterial.new()
	if kind == "cog":
		shader.code = "shader_type sky;\nuniform float night = 1.0;\nvoid sky() {\n\tfloat height = clamp(normalize(EYEDIR).y, 0.0, 1.0);\n\tCOLOR = mix(vec3(0.55, 0.58, 0.62), vec3(0.28, 0.32, 0.38), height) * night;\n}\n"
		material.shader = shader
		material.set_shader_parameter("night", _night)
		return material
	if kind == "tt" or kind == "ff" or not PROFILES.has(kind):
		shader.code = FileAccess.get_file_as_string(SKY_SHADER_PATH)
		material.shader = shader
		material.set_shader_parameter("gradient_tex", GRADIENT)
		material.set_shader_parameter("cloud_tex", CLOUDS)
		material.set_shader_parameter("farm_horizon", kind == "ff")
		material.set_shader_parameter("night", _night)
		return material
	var profile: Dictionary = PROFILES[kind]
	shader.code = FileAccess.get_file_as_string(HOOD_SHADER_PATH)
	material.shader = shader
	material.set_shader_parameter("sky_tex", load(str(profile["sky"])))
	material.set_shader_parameter("zenith_tex", load(str(profile["zenith"])))
	material.set_shader_parameter("crop", profile["crop"])
	material.set_shader_parameter("repeats", float(profile["repeats"]))
	material.set_shader_parameter("zenith_mode", int(profile["zenith_mode"]))
	material.set_shader_parameter("night", _night)
	return material


func set_night(amount: float) -> void:
	_night = clampf(amount, 0.0, 1.0)
	_dim()


## A firework show turns the sky down. A sky that is night already needs much less of that.
func _dim() -> void:
	if _material:
		_material.set_shader_parameter("night", lerpf(_night, 1.0, 0.75 * float(_hour.get("star_glow", 0.0))))


## The colors, stars, sun and moon of this time of day. See day_sky.gdshaderinc.
func set_hour(look: Dictionary) -> void:
	_hour = look
	if _material == null or kind == "cog":
		return
	for part: String in look:
		_material.set_shader_parameter(part, look[part])
	_dim()


func _world() -> WorldEnvironment:
	var host := get_parent()
	if host == null:
		return null
	var found := host.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if found:
		return found
	var created := WorldEnvironment.new()
	created.name = "WorldEnvironment"
	host.add_child(created)
	return created


func _on_node_added(node: Node) -> void:
	if _rescan or not _is_card(node):
		return
	var host := get_parent()
	if host != null and host.is_ancestor_of(node):
		_rescan = true


## The same names _collect_imported hides.
func _is_card(node: Node) -> bool:
	if not (node is Node3D):
		return false
	var node_name := str(node.name)
	if node_name == "cloud1" or node_name == "cloud2" or node_name == "DDSky":
		return true
	return node is MeshInstance3D and (node_name == "Sky" or node_name.begins_with("Sky2"))


func _collect_imported(node: Node) -> void:
	if node == null or node == self:
		return
	var node_name := str(node.name)
	if node_name == "cloud1" or node_name == "cloud2":
		if node is Node3D:
			_hidden.append(node as Node3D)
		var parent := node.get_parent()
		if parent is Node3D and parent != get_parent() and not _hidden.has(parent):
			_hidden.append(parent as Node3D)
	elif node_name == "DDSky" and node is Node3D:
		_hidden.append(node as Node3D)
	elif node is MeshInstance3D and (node_name == "Sky" or node_name.begins_with("Sky2")):
		_hidden.append(node as Node3D)
	for child in node.get_children():
		if child == self:
			continue
		_collect_imported(child)


func _hide_imported() -> void:
	for node in _hidden:
		if is_instance_valid(node) and node.visible:
			node.visible = false


func _show_imported() -> void:
	for node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	var world := _world()
	if world and _original_environment:
		world.environment = _original_environment
