extends Node3D

## What moves on the casino furniture: the chasing bulbs of a slot machine, the beans that jump out of
## the fountain, the glow of the neon sign, and the twinkles on the golden machine.

const _LIGHTS := preload("res://scenes/slots/slot_lights.gd")
const _COLORS: Array[Color] = [Color(0.95, 0.2, 0.24), Color(1.0, 0.56, 0.12), Color(1.0, 0.88, 0.2), Color(0.3, 0.76, 0.32), Color(0.2, 0.58, 0.96), Color(0.58, 0.3, 0.88), Color(1.0, 0.48, 0.74)]
const _BEANS := 54
## Where the beans come out, and the bowl they land in.
const _TOP := 3.9
const _BOWL := 1.15
const _GOLD_SPOTS := 7

var _beans: MultiMesh
var _stars: Array[Sprite3D] = []
var _sign: StandardMaterial3D
var _clock := randf() * 10.0


## Everything a piece of furniture needs. Other furniture is left alone.
static func dress(model: Node3D, id: String) -> void:
	match id:
		"11000", "11001":
			model.add_child(_LIGHTS.new())
			if id == "11001":
				var twinkles := new() as Node3D
				model.add_child(twinkles)
				twinkles.call("_make_stars")
		"11010":
			var glow := new() as Node3D
			model.add_child(glow)
			glow.call("_light_sign", model)
		"11013":
			var spout := new() as Node3D
			model.add_child(spout)
			spout.call("_make_beans")


func _make_stars() -> void:
	for at: int in _GOLD_SPOTS:
		var star := Sprite3D.new()
		star.texture = _star()
		star.pixel_size = 0.011
		star.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		star.shaded = false
		star.modulate.a = 0.0
		add_child(star)
		_stars.append(star)


static var _glint: Texture2D


## A little four-pointed twinkle.
static func _star() -> Texture2D:
	if _glint == null:
		var paint := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y: int in 64:
			for x: int in 64:
				var off := (Vector2(x, y) - Vector2(31.5, 31.5)).abs() / 32.0
				var bright := clampf(1.0 - pow(pow(off.x, 0.5) + pow(off.y, 0.5), 2.0), 0.0, 1.0)
				paint.set_pixel(x, y, Color(1.0, 1.0, 0.86, clampf(bright * 2.2, 0.0, 1.0)))
		_glint = ImageTexture.create_from_image(paint)
	return _glint


func _light_sign(model: Node3D) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var coat := mesh.get_active_material(0) as StandardMaterial3D
		if coat == null:
			continue
		_sign = coat.duplicate() as StandardMaterial3D
		_sign.emission_enabled = true
		_sign.emission_texture = _sign.albedo_texture
		_sign.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		_sign.emission = Color.WHITE
		mesh.set_surface_override_material(0, _sign)


func _make_beans() -> void:
	var bean := SphereMesh.new()
	bean.radius = 0.1
	bean.height = 0.3
	bean.radial_segments = 10
	bean.rings = 6
	var coat := StandardMaterial3D.new()
	coat.vertex_color_use_as_albedo = true
	coat.roughness = 0.25
	bean.material = coat
	_beans = MultiMesh.new()
	_beans.transform_format = MultiMesh.TRANSFORM_3D
	_beans.use_colors = true
	_beans.mesh = bean
	_beans.instance_count = _BEANS
	for at: int in _BEANS:
		_beans.set_instance_color(at, _COLORS[at % _COLORS.size()])
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _beans
	shown.custom_aabb = AABB(Vector3(-2.2, 0.0, -2.2), Vector3(4.4, 6.0, 4.4))
	add_child(shown)


func _process(delta: float) -> void:
	_clock += delta
	if _beans != null:
		for at: int in _BEANS:
			_beans.set_instance_transform(at, _bean_at(at))
	if _sign != null:
		# It hums along, and blinks off for a moment now and then.
		var beat := fposmod(_clock, 9.0)
		var off := beat > 8.55 and fposmod(beat * 11.0, 1.0) < 0.45
		_sign.emission_energy_multiplier = 0.0 if off else 0.5 + 0.08 * sin(_clock * 5.0)
	for at: int in _stars.size():
		var life := fposmod(_clock * 0.55 + float(at) / float(_GOLD_SPOTS), 1.0)
		var turn := floori(_clock * 0.55 + float(at) / float(_GOLD_SPOTS)) * 7 + at * 3
		var star := _stars[at]
		star.position = Vector3(fposmod(float(turn) * 0.618, 1.0) * 3.4 - 1.7, 0.5 + fposmod(float(turn) * 0.377, 1.0) * 5.4, 1.0)
		star.modulate.a = sin(life * PI)
		star.scale = Vector3.ONE * (0.4 + 0.8 * sin(life * PI))


## Up out of the top, over the edge of the small bowls, and down into the big one.
func _bean_at(at: int) -> Transform3D:
	var life := fposmod(_clock * 0.62 + float(at) / float(_BEANS), 1.0)
	var way := float(at) * 2.399
	var far := 1.3 + 0.35 * fposmod(float(at) * 0.618, 1.0)
	var up := 1.0 + 0.45 * fposmod(float(at) * 0.377, 1.0)
	# A throw that starts at the top and lands in the bowl when `life` is over.
	var high := lerpf(_TOP, _BOWL, life) + 4.0 * (up + 0.4) * life * (1.0 - life)
	var turned := Basis(Vector3(cos(way), 0.4, sin(way)).normalized(), life * 9.0 + float(at))
	return Transform3D(turned, Vector3(cos(way) * far * life, high, sin(way) * far * life))
