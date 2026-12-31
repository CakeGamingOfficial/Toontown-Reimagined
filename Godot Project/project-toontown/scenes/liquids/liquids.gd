extends RefCounted

## Gives every body of water, lava, oil and acid its moving surface. Models are
## found by node name and only their material changes, so swimming, fishing and
## the solids, which go by those same names, are not affected.

const _RIPPLES := "res://assets/liquids/ripples.png"
const _WATER := "res://scenes/liquids/water.gdshader"
const _FALL := "res://scenes/liquids/fall.gdshader"
const _LAVA := "res://scenes/liquids/lava.gdshader"
const _OIL := "res://scenes/liquids/oil.gdshader"

## Shallow, deep and foam, by the place the picture came from. Each keeps the
## color its water always had.
const _HUES: Dictionary[String, Array] = {
	"toontown_central": ["6fd4ee", "1a7fc8", "effcff"],
	"donalds_dock": ["4db4ee", "0b4fc4", "e6f7ff"],
	"daisy_gardens": ["55cfa4", "0b7f64", "e9ffee"],
	"minnies_melodyland": ["6fe3ee", "0f93bd", "f3ffff"],
	"the_burrrgh": ["9fe4f6", "2a94c4", "ffffff"],
	"donalds_dreamland": ["7c98f4", "2a3cb8", "efe6ff"],
	"acorn_acres": ["7fdcd4", "1f8c9c", "f1fffa"],
	"toon_estate": ["7fe3d4", "1c9c9c", "f3fffb"],
	"funny_farm": ["7fd8d8", "2b8f9e", "f3fffb"],
	"acorn_playground/pancake": ["f0a850", "a8500f", "ffe6a8"],
	"acorn_playground": ["6fcfe4", "1f7fae", "fff6df"],
	"minigames": ["52bcf2", "0d58cc", "effaff"],
	"treehouse": ["6fe0c8", "16907f", "effff6"],
	"racing": ["7fd2dc", "2a7c94", "f3ffff"],
	"minigolf": ["7fdcec", "1b83bd", "f3ffff"],
	"estate": ["8fe0f0", "2c97c4", "ffffff"],
}
## What makes a playground's water its own: the row of the charms picture that floats
## on it, how far apart those are, how many there are, if they get bright colors, and
## the pattern in water.gdshader.
const _CHARMS := "res://assets/liquids/charms.png"
const _THEMES: Dictionary[String, Array] = {
	"toontown_central": [0, 10.0, 0.3, 0.0, 0],
	"daisy_gardens": [1, 8.0, 0.34, 0.0, 0],
	"minnies_melodyland": [2, 10.0, 0.36, 1.0, 2],
	"the_burrrgh": [3, 10.0, 0.26, 0.0, 3],
	"donalds_dreamland": [4, 9.0, 0.38, 0.0, 4],
	"acorn_acres": [5, 9.0, 0.3, 0.0, 0],
	"acorn_playground/pancake": [5, 11.0, 0.18, 0.0, 0],
	"acorn_playground": [5, 9.0, 0.3, 0.0, 0],
	"funny_farm": [6, 9.0, 0.28, 0.0, 0],
	"donalds_dock": [7, 16.0, 0.24, 0.0, 1],
}
const _ACID := ["9be63a", "2f8a16", "f0ffb0"]

## Everything a toon can stand or swim in, as flat triangles in the world. Folding a
## street frees the models, so this is the only record of where its water is.
static var pools: Array[Dictionary] = []

static var _made: Dictionary[String, ShaderMaterial] = {}


## Call it once the solids of a place are made, or before a street is folded.
static func dress(node: Node) -> void:
	_forget()
	_dress_all(node)


static func _dress_all(node: Node) -> void:
	if node is MeshInstance3D:
		_dress_mesh(node as MeshInstance3D)
	for child: Node in node.get_children():
		_dress_all(child)


## Water for a pond that is only painted on the ground, a hair above the paint.
## radii is how far it reaches in each direction, starting along X.
static func lay_pond(host: Node3D, center: Vector3, radii: PackedFloat32Array, hue: String) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in radii.size():
		for corner: int in [-1, index, index + 1]:
			var reach := 0.0 if corner < 0 else radii[corner % radii.size()]
			var turn := TAU * float(maxi(corner, 0)) / float(radii.size())
			# There is no bottom to measure, so each corner says how far in it is.
			tool.set_uv(Vector2(radii[index] if corner < 0 else 0.0, 0.0))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(cos(turn) * reach, 0.0, sin(turn) * reach))
	var pond := MeshInstance3D.new()
	pond.name = "LaidWater"
	pond.mesh = tool.commit()
	pond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(pond)
	pond.global_position = center
	var paint := _new(_WATER, false, "laid|" + hue)
	_tint(paint, _HUES[hue])
	_theme(paint, hue)
	paint.set_shader_parameter("clear", 0.0)
	paint.set_shader_parameter("painted", 1.0)
	pond.material_override = paint
	_forget()
	_note(pond, "water", _HUES[hue])
	return pond


## What is at this spot with its surface above it, or nothing.
static func pool_at(feet: Vector3) -> Dictionary:
	for pool: Dictionary in pools:
		var box: AABB = _settled(pool)
		if feet.y > box.end.y + 0.12 or feet.y < box.end.y - 45.0:
			continue
		if feet.x < box.position.x or feet.x > box.end.x or feet.z < box.position.z or feet.z > box.end.z:
			continue
		var at := Vector2(feet.x, feet.z)
		var tris: PackedVector2Array = pool["tris"]
		for index: int in range(0, tris.size() - 2, 3):
			if Geometry2D.point_is_inside_triangle(at, tris[index], tris[index + 1], tris[index + 2]):
				return pool
	return {}


## The lava, acid or oil nearest to this spot.
static func thick_pool_near(at: Vector3, reach: float) -> Dictionary:
	var best := {}
	var gap := reach
	for pool: Dictionary in pools:
		if String(pool["kind"]) in ["water", "fall"]:
			continue
		var box: AABB = _settled(pool)
		var away := at.distance_to(at.clamp(box.position, box.end))
		if away < gap and (pool["tris"] as PackedVector2Array).size() >= 3:
			gap = away
			best = pool
	return best


## Anywhere on its surface.
static func spot_on(pool: Dictionary) -> Vector3:
	var tris: PackedVector2Array = pool["tris"]
	var first := (randi() % (tris.size() / 3)) * 3
	var a := randf()
	var b := randf()
	if a + b > 1.0:
		a = 1.0 - a
		b = 1.0 - b
	var at := tris[first] + (tris[first + 1] - tris[first]) * a + (tris[first + 2] - tris[first]) * b
	return Vector3(at.x, float(pool["y"]), at.y)


static func _forget() -> void:
	pools = pools.filter(func(pool: Dictionary) -> bool: return is_instance_id_valid(int(pool["place"])))


static func _note(piece: MeshInstance3D, kind: String, colors: Array) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var place: Node = piece
	while place.get_parent() != null and place.get_parent() != tree.root:
		place = place.get_parent()
	var faces := piece.mesh.get_faces()
	var pool := {
		"place": place.get_instance_id(), "kind": kind, "y": 0.0, "faces": faces, "piece": piece.get_instance_id(), "tris": PackedVector2Array(), "box": AABB(),
		"shallow": Color(String(colors[0])), "deep": Color(String(colors[1])), "glow": Color(String(colors[2])),
	}
	pools.append(pool)
	if piece.is_inside_tree():
		_settled(pool)


## A mint puts its rooms in place after they are made, so those are measured late.
static func _settled(pool: Dictionary) -> AABB:
	if not pool.has("faces"):
		return pool["box"]
	var piece := instance_from_id(int(pool["piece"])) as MeshInstance3D if is_instance_id_valid(int(pool["piece"])) else null
	if piece == null or not piece.is_inside_tree():
		return AABB(Vector3.ONE * 1.0e6, Vector3.ZERO)
	var flat := PackedVector2Array()
	var box := AABB()
	var faces: PackedVector3Array = pool["faces"]
	for index: int in faces.size():
		var at := piece.global_transform * faces[index]
		box = AABB(at, Vector3.ZERO) if index == 0 else box.expand(at)
		flat.append(Vector2(at.x, at.z))
	pool["tris"] = flat
	pool["box"] = box
	pool["y"] = box.end.y
	pool.erase("faces")
	return box


static func _dress_mesh(piece: MeshInstance3D) -> void:
	if piece.mesh == null or piece.mesh.get_surface_count() == 0:
		return
	var kind := kind_of(piece)
	if kind == "":
		return
	var colors: Array = _ACID
	for surface: int in piece.mesh.get_surface_count():
		var paint := piece.get_active_material(surface) as BaseMaterial3D
		if paint != null and paint.albedo_color.a > 0.05:
			if kind in ["water", "fall"]:
				colors = _HUES[_place(paint, piece)]
			piece.set_surface_override_material(surface, _material(kind, paint, piece))
	if kind != "fall" and String(piece.name) != "bottom_surface":
		_note(piece, kind, colors)


## "water", "fall", "lava", "oil", "slick", "acid", or nothing for anything else.
static func kind_of(piece: Node) -> String:
	var low := String(piece.name).to_lower()
	var above := String(piece.get_parent().name).to_lower() if piece.get_parent() != null else ""
	if low == "moltenlava":
		return "lava"
	if low == "oil":
		return "oil"
	if low == "oilslicks":
		return "slick"
	if low == "paint" and above.contains("paintmixer"):
		return "acid"
	if low == "mesh_tide1":
		return "fall"
	if low == "water" and above == "terrain":
		# The runoff round Sellbot HQ is as dirty as the rest of the place.
		return "oil"
	if low in ["top_surface", "bottom_surface", "lake", "water", "water1", "water_surface", "water_mesh", "water_level", "water_top1", "water_top2", "pondwater", "fishing_pond_water"]:
		return "water"
	if above == "mainfloor" and low == "node22" and _whole_path_has(piece, "toontown_central"):
		# Toontown Central's pond and river never got a name.
		return "water"
	if low.ends_with("pd_water") or low.ends_with("sz_water") or low.ends_with("street_water_water_1") or low.contains("fountainwater"):
		return "water"
	if (above == "frozen_pond" and low == "node34") or (above.begins_with("waterpound") and low == "node2") or (above == "g9" and low == "o44"):
		return "water"
	return ""


static func _whole_path_has(node: Node, part: String) -> bool:
	while node != null:
		if String(node.name).to_lower().contains(part) or node.scene_file_path.contains(part):
			return true
		node = node.get_parent()
	return false


## One of each, for the warm-up at the start of the game.
static func samples() -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	for path: String in [_WATER, _FALL]:
		for lit: bool in [false, true]:
			out.append(_new(path, lit, "sample"))
	for path: String in [_LAVA, _OIL]:
		out.append(_new(path, false, "sample"))
	for path: String in ["ring", "drop", "bubble", "underwater", "fish_spot"]:
		out.append(_new("res://scenes/liquids/%s.gdshader" % path, false, "sample"))
	return out


static func _material(kind: String, paint: BaseMaterial3D, piece: MeshInstance3D) -> ShaderMaterial:
	var lit := paint.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED
	var through := paint.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	if kind == "lava":
		return _new(_LAVA, false, kind)
	if kind == "oil":
		return _new(_OIL, false, kind)
	if kind == "slick":
		return _slick(paint)
	var hue := _place(paint, piece) if kind != "acid" else "acid"
	var colors: Array = _ACID if kind == "acid" else _HUES[hue]
	var key := "%s|%s|%s|%s|%d" % [kind, hue, lit, through, paint.render_priority]
	var made := _new(_FALL if kind == "fall" else _WATER, lit, key)
	made.render_priority = paint.render_priority
	_tint(made, colors)
	if kind == "fall":
		made.set_shader_parameter("low", (piece.global_transform * piece.get_aabb()).position.y if piece.is_inside_tree() else 0.0)
	elif kind == "acid":
		made.set_shader_parameter("clear", 0.0)
		made.set_shader_parameter("bubbles", 1.0)
		made.set_shader_parameter("speed", 1.6)
	else:
		# Some models have no bottom under the water, so theirs hides it.
		made.set_shader_parameter("clear", 0.36 if through else 0.0)
		var wide := piece.get_aabb().size * piece.global_basis.get_scale() if piece.is_inside_tree() else piece.get_aabb().size
		var across := maxf(wide.x, maxf(wide.y, wide.z))
		# A fountain needs small ripples and a river seen from a kart needs big ones.
		if across < 16.0:
			made = _sized(made, key, across * 0.9)
		elif across > 1000.0:
			made = _sized(made, key, 90.0)
		else:
			_theme(made, hue)
	# The solids skip anything see-through, and a shader doesn't say if it is.
	if through:
		made.set_meta("see_through", true)
	return made


static func _tint(made: ShaderMaterial, colors: Array) -> void:
	made.set_shader_parameter("shallow", Color(String(colors[0])))
	made.set_shader_parameter("deep", Color(String(colors[1])))
	made.set_shader_parameter("glow", Color(String(colors[2])))


static func _theme(made: ShaderMaterial, hue: String) -> void:
	var theme: Array = _THEMES.get(hue, [])
	if theme.is_empty():
		return
	if hue in ["toontown_central", "donalds_dreamland"]:
		# Their pond floors are green and yellow, which would tint clear water.
		made.set_shader_parameter("body", 0.68)
	made.set_shader_parameter("charms", load(_CHARMS))
	for index: int in 4:
		made.set_shader_parameter(["charm_row", "charm_gap", "charm_share", "charm_paint"][index], float(theme[index]))
	made.set_shader_parameter("pattern", int(theme[4]))


static func _sized(from: ShaderMaterial, key: String, span: float) -> ShaderMaterial:
	var name := "%s|%.0f" % [key, span]
	if not _made.has(name):
		_made[name] = from.duplicate() as ShaderMaterial
		# The bits that float on a playground would be giants in a fountain.
		_made[name].set_shader_parameter("charm_row", -1.0)
		_made[name].set_shader_parameter("pattern", 0)
		_made[name].set_shader_parameter("span", maxf(span, 1.0))
		_made[name].set_shader_parameter("fathom", 1.5 if span < 16.0 else 12.0)
	return _made[name]


static func _slick(paint: BaseMaterial3D) -> ShaderMaterial:
	var key := "slick"
	if _made.has(key):
		return _made[key]
	var made := ShaderMaterial.new()
	var shader := Shader.new()
	# The puddle's outline is in the old picture's alpha.
	shader.code = (load(_OIL) as Shader).code.replace("render_mode unshaded", "render_mode blend_mix, depth_draw_never, unshaded").replace("varying vec3 spot;", "uniform sampler2D outline : filter_linear_mipmap;\nvarying vec3 spot;").replace("//SHAPE", "ALPHA = texture(outline, UV).a;")
	made.shader = shader
	made.set_shader_parameter("ripples", load(_RIPPLES))
	made.set_shader_parameter("outline", paint.albedo_texture)
	made.set_shader_parameter("span", 24.0)
	made.set_shader_parameter("sheen", 0.6)
	made.render_priority = paint.render_priority
	made.set_meta("see_through", true)
	_made[key] = made
	return made


static func _new(path: String, lit: bool, key: String) -> ShaderMaterial:
	var name := "%s|%s|%s" % [path, lit, key]
	if _made.has(name):
		return _made[name]
	var made := ShaderMaterial.new()
	made.shader = _shader(path, lit)
	made.set_shader_parameter("ripples", load(_RIPPLES))
	_made[name] = made
	return made


static var _lit: Dictionary[String, Shader] = {}


static func _shader(path: String, lit: bool) -> Shader:
	var plain := load(path) as Shader
	if not lit:
		return plain
	if not _lit.has(path):
		_lit[path] = Shader.new()
		_lit[path].code = plain.code.replace(", unshaded;", ";")
	return _lit[path]


static func _place(paint: BaseMaterial3D, piece: Node) -> String:
	# The model comes first. Areas share pictures, so a picture can be from somewhere else.
	var node := piece
	while node != null:
		if node.scene_file_path.begins_with("res://assets/"):
			var hue := _hue_in(node.scene_file_path)
			if hue != "":
				return hue
		node = node.get_parent()
	var path := paint.albedo_texture.resource_path if paint.albedo_texture != null else ""
	var found := _hue_in(path)
	return found if found != "" else "toontown_central"


static func _hue_in(path: String) -> String:
	for hue: String in ["treehouse"] + _HUES.keys():
		if path.contains("/%s" % hue):
			return hue
	return "minigames" if path.contains("/parties/") else ""
