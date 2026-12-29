extends Node3D

## The dark Halloween sky and the dimmed town, from HalloweenHolidayDecorator. The streetlights
## and their ghosts are left bright, as they were in the original.

const _TINT_SHADER := preload("res://scenes/effects/firework_dusk.gdshader")
const _GLOW_SHADER := preload("res://scenes/effects/halloween_lamp.gdshader")
const _FIREWORK_SHOW := preload("res://scenes/effects/firework_show.gd")
const _PLACES := preload("res://scenes/places/hood_places.gd")
## The town's color at night.
const _TINT := Color(0.55, 0.55, 0.65)
## Donald's Dreamland is painted as night already.
const _TINT_DREAMLAND := Color(0.82, 0.82, 0.9)
## Seconds for night to fall.
const _FALL := 2.5
## Under the fireworks and their own night, which start at 100.
const _OVER := 90
## Cog building rooms hang this high over their street, and they have their own light.
const _ROOMS_ABOVE := 200.0
const _LAMPS: Array[String] = ["light", "lamp", "prop_post"]

var _tint: ShaderMaterial
var _view: MeshInstance3D
var _glows: Array[ShaderMaterial] = []
var _dark := 0.0
var _color := _TINT


## Night over an outdoor place. With sudden it is already night when the toon arrives.
static func begin(host: Node3D, sudden: bool) -> void:
	if not _outdoors(host) or host.get_node_or_null("HalloweenNight") != null:
		return
	var night: Node3D = (load("res://scenes/effects/halloween_night.gd") as GDScript).new()
	night.name = "HalloweenNight"
	night.set("_dark", 1.0 if sudden else 0.0)
	host.set_meta("halloween_night", true)
	host.add_child(night)


static func finish(host: Node3D) -> void:
	host.remove_meta("halloween_night")
	var night := host.get_node_or_null("HalloweenNight")
	if night != null:
		night.free()


## Cog HQs keep their own sky, rooms have none, and the Toontorial stays easy to see.
static func _outdoors(host: Node3D) -> bool:
	var path := host.scene_file_path
	if str(host.get("sky_kind")) == "cog" or path.contains("/interiors/") or path.contains("/cog_hq/"):
		return false
	return not _PLACES.is_house(path) and not path.ends_with("tutorial_zone.tscn")


func _ready() -> void:
	if str(get_parent().get("sky_kind")) == "dl":
		_color = _TINT_DREAMLAND
	_tint = ShaderMaterial.new()
	_tint.shader = _TINT_SHADER
	_tint.render_priority = _OVER
	var card := QuadMesh.new()
	card.size = Vector2.ONE
	_view = MeshInstance3D.new()
	_view.name = "Tint"
	_view.mesh = card
	_view.material_override = _tint
	_view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_view.extra_cull_margin = 16384.0
	add_child(_view)
	_light_lamps()
	_paint()


func _process(delta: float) -> void:
	_dark = minf(1.0, _dark + delta / _FALL)
	_paint()


func _paint() -> void:
	var camera := get_viewport().get_camera_3d()
	var indoors := camera != null and camera.global_position.y > _ROOMS_ABOVE
	# A firework show brings a darker night of its own. Two at once would be nearly black.
	var amount := 0.0 if indoors or _FIREWORK_SHOW.playing(get_parent()) != null else _dark
	var color := Color.WHITE.lerp(_color, amount)
	_tint.set_shader_parameter("tint", Vector3(color.r, color.g, color.b))
	_view.visible = amount > 0.002
	for glow in _glows:
		glow.set_shader_parameter("lost", Vector3(1.0 - color.r, 1.0 - color.g, 1.0 - color.b))


## Gives each decorated streetlight back exactly the light that the tint takes away.
func _light_lamps() -> void:
	var made: Dictionary = {}
	for prop in get_parent().find_children("HolidayProp", "Node", true, false):
		var post := str(prop.get_parent().name)
		if not _LAMPS.any(func(word: String) -> bool: return post.contains(word)):
			continue
		for part in prop.find_children("*", "MeshInstance3D", true, false):
			var mesh := part as MeshInstance3D
			if mesh.mesh == null or mesh.mesh.get_surface_count() != 1:
				continue
			var paint := mesh.get_active_material(0) as BaseMaterial3D
			if paint == null or paint.albedo_texture == null or str(mesh.name).to_lower().contains("shadow"):
				continue
			if not made.has(paint):
				var glow := ShaderMaterial.new()
				glow.shader = _GLOW_SHADER
				glow.render_priority = _OVER + 1
				glow.set_shader_parameter("picture", paint.albedo_texture)
				glow.set_shader_parameter("shade", paint.albedo_color)
				made[paint] = glow
				_glows.append(glow)
			mesh.material_overlay = made[paint]
