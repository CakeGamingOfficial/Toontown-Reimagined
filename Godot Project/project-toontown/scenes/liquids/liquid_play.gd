extends Node3D

## Makes liquids answer the toons in them: ripples where someone wades, a splash
## for whoever drops in, bubbles from swimmers, slow pops on lava and acid, and the
## view under the water. Every ripple in a place is one draw, and so is every drop.

const _LIQUIDS := preload("res://scenes/liquids/liquids.gd")
const _RINGS := 48
const _DROPS := 220
const _BUBBLES := 70
## Ripples, then drops, by what the toon is standing in.
const _TINTS: Dictionary[String, Array] = {
	"acid": ["f0ffb0", "9be63a"],
	"lava": ["fff09a", "ff9a2a"],
	"oil": ["8f9ac8", "2a2638"],
	"slick": ["8f9ac8", "2a2638"],
}
const _SPLASHES: PackedStringArray = ["res://assets/audio/sfx/TT_splash1.ogg", "res://assets/audio/sfx/TT_splash2.ogg"]
## A toon is about this tall in the water. Deeper than this and nothing breaks the surface.
const _TALL := 4.6

var _rings: MultiMesh
var _drops: MultiMesh
var _bubbles: MultiMesh
var _cards: Array[MultiMeshInstance3D] = []
var _next := [0, 0, 0]
var _until := [0.0, 0.0, 0.0]
var _clock := 0.0
var _swimmers: Dictionary[int, Dictionary] = {}
var _veil: MeshInstance3D
var _veil_paint: ShaderMaterial
var _pop_wait := 0.0
var _toon: Node3D
var _others: Callable
var _sounds: Array[AudioStreamPlayer3D] = []


## toon is this player's own, and others gives everyone else's.
func bind(toon: Node3D, others: Callable) -> void:
	_toon = toon
	_others = others


func _ready() -> void:
	top_level = true
	var card := QuadMesh.new()
	card.size = Vector2(2.0, 2.0)
	var flat := PlaneMesh.new()
	flat.size = Vector2(2.0, 2.0)
	_rings = _many(flat, "ring", _RINGS)
	_drops = _many(card, "drop", _DROPS)
	_bubbles = _many(card, "bubble", _BUBBLES)
	_veil = MeshInstance3D.new()
	_veil.mesh = QuadMesh.new()
	_veil_paint = ShaderMaterial.new()
	_veil_paint.shader = load("res://scenes/liquids/underwater.gdshader")
	_veil_paint.render_priority = 100
	_veil_paint.set_shader_parameter("ripples", load("res://assets/liquids/ripples.png"))
	_veil.material_override = _veil_paint
	_veil.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	_veil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_veil.visible = false
	add_child(_veil)
	for path: String in _SPLASHES:
		var player := ToonAudio.effect_3d()
		player.stream = ToonAudio.stream(path)
		player.unit_size = 24.0
		player.max_distance = 160.0
		add_child(player)
		_sounds.append(player)


func _many(mesh: Mesh, kind: String, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	for index: int in count:
		many.set_instance_custom_data(index, Color(-99.0, 0.0, 0.0, -99.0))
	var paint := ShaderMaterial.new()
	paint.shader = load("res://scenes/liquids/%s.gdshader" % kind)
	paint.render_priority = 2
	var the_show := MultiMeshInstance3D.new()
	the_show.multimesh = many
	the_show.material_override = paint
	the_show.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	the_show.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	the_show.visible = false
	add_child(the_show)
	_cards.append(the_show)
	return many


func _process(delta: float) -> void:
	_clock += delta
	for index: int in _cards.size():
		var on: bool = _clock < float(_until[index])
		_cards[index].visible = on
		if on:
			(_cards[index].material_override as ShaderMaterial).set_shader_parameter("now", _clock)
	_look_under()


func _physics_process(delta: float) -> void:
	if _LIQUIDS.pools.is_empty():
		return
	var here: Array[Node3D] = []
	if _toon != null and is_instance_valid(_toon) and _toon.is_inside_tree():
		here.append(_toon)
	if _others.is_valid():
		here.append_array(_others.call() as Array[Node3D])
	for toon: Node3D in here:
		_follow(toon, delta)
	_simmer(delta)


## How deep the toon stands in something, in feet. Zero on dry land.
static func depth_at(feet: Vector3) -> float:
	var pool := _LIQUIDS.pool_at(feet)
	return maxf(float(pool["y"]) - feet.y, 0.0) if not pool.is_empty() else 0.0


func _follow(toon: Node3D, delta: float) -> void:
	var id := toon.get_instance_id()
	var feet := toon.global_position
	var was: Dictionary = _swimmers.get(id, {})
	if was.is_empty() or feet.distance_to(was["at"]) > 6.0:
		# Just arrived, or teleported. That is not a splash.
		_swimmers[id] = {"at": feet, "wet": not _LIQUIDS.pool_at(feet).is_empty(), "went": 0.0, "wait": 0.0, "breath": 1.0}
		return
	var speed := (feet - (was["at"] as Vector3)) / maxf(delta, 0.001)
	was["at"] = feet
	if not toon.is_visible_in_tree():
		return
	var pool := _LIQUIDS.pool_at(feet)
	if pool.is_empty():
		was["wet"] = false
		return
	var kind := String(pool["kind"])
	var top := Vector3(feet.x, float(pool["y"]), feet.z)
	var deep := top.y - feet.y
	var hue := _hue(pool)
	if not bool(was["wet"]):
		was["wet"] = true
		if speed.y < -7.0:
			splash(top, hue, clampf(-speed.y / 34.0, 0.3, 1.0))
	elif deep < _TALL and speed.y > 14.0 and not bool(was.get("leapt", false)):
		was["leapt"] = true
		splash(top, hue, 0.55)
	if speed.y < 4.0:
		was["leapt"] = false
	var along := Vector2(speed.x, speed.z).length()
	was["went"] = float(was["went"]) + along * delta
	was["wait"] = float(was["wait"]) + delta
	if deep < _TALL + 0.6:
		var moving := along > 2.0
		if (moving and float(was["went"]) > 2.6) or (not moving and float(was["wait"]) > 1.3):
			was["went"] = 0.0
			was["wait"] = 0.0
			ring(top, hue[0], (1.7 + minf(deep, 3.0) * 0.5) * (1.25 if moving else 0.9), 1.1 if moving else 1.5)
			if moving and deep > 0.15:
				var way := Vector3(speed.x, 0.0, speed.z).normalized()
				_throw(top + way * 0.6, hue[1], 3 if deep < 2.0 else 5, 5.5, 0.5, way * 4.0)
	if kind == "water" and deep > _TALL - 0.6:
		was["breath"] = float(was["breath"]) - delta * (1.6 if along > 6.0 else 1.0)
		if float(was["breath"]) <= 0.0:
			was["breath"] = randf_range(0.7, 1.5)
			var mouth := feet + Vector3(0.0, 3.4, 0.0) - toon.global_basis.z.normalized() * -1.8
			for index: int in randi_range(3, 6):
				bubble(mouth + _scatter(0.4), top.y, randf_range(0.09, 0.26))


## A burst of drops with rings around it. size runs from 0 to 1.
func splash(at: Vector3, hue: Array[Color], size: float) -> void:
	ring(at, hue[0], 3.0 + size * 5.0, 1.0 + size * 0.5)
	ring(at + Vector3.UP * 0.01, hue[0], 1.8 + size * 2.6, 0.8)
	_throw(at, hue[1], roundi(12.0 + size * 34.0), 9.0 + size * 15.0, 0.75 + size * 0.5, Vector3.ZERO)
	var player := _sounds[randi() % _sounds.size()]
	player.global_position = at
	player.volume_db = linear_to_db(0.25 + size * 0.5)
	player.pitch_scale = randf_range(0.92, 1.1) * (1.15 - size * 0.2)
	player.play()


func ring(at: Vector3, tint: Color, wide: float, seconds: float) -> void:
	var index: int = _next[0]
	_next[0] = (index + 1) % _RINGS
	_rings.set_instance_transform(index, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05))
	_rings.set_instance_color(index, tint)
	_rings.set_instance_custom_data(index, Color(_clock, wide, seconds, randf()))
	_until[0] = maxf(float(_until[0]), _clock + seconds)


func _throw(at: Vector3, tint: Color, count: int, up: float, out: float, along: Vector3) -> void:
	for step: int in count:
		var index: int = _next[1]
		_next[1] = (index + 1) % _DROPS
		var turn := randf() * TAU
		var way := Vector3(cos(turn), 0.0, sin(turn))
		var speed := way * randf_range(1.0, 7.0) * out + along + Vector3.UP * up * randf_range(0.45, 1.0)
		_drops.set_instance_transform(index, Transform3D(Basis.IDENTITY, at + way * randf_range(0.2, 0.9)))
		_drops.set_instance_color(index, Color(tint.lerp(Color.WHITE, randf() * 0.55), randf_range(0.07, 0.2)))
		_drops.set_instance_custom_data(index, Color(speed.x, speed.y, speed.z, _clock))
	_until[1] = maxf(float(_until[1]), _clock + 2.0)


func bubble(at: Vector3, surface: float, wide: float) -> void:
	var index: int = _next[2]
	_next[2] = (index + 1) % _BUBBLES
	var rise := randf_range(3.2, 5.4)
	_bubbles.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
	_bubbles.set_instance_color(index, Color(1.0, 1.0, 1.0, wide))
	_bubbles.set_instance_custom_data(index, Color(_clock, rise, maxf(surface - at.y, 0.0), randf()))
	_until[2] = maxf(float(_until[2]), _clock + (surface - at.y) / rise)


## Lava, acid and oil bubble by themselves near whoever is looking.
func _simmer(delta: float) -> void:
	_pop_wait -= delta
	if _pop_wait > 0.0 or _toon == null or not is_instance_valid(_toon):
		return
	_pop_wait = randf_range(0.12, 0.4)
	var pool := _LIQUIDS.thick_pool_near(_toon.global_position, 60.0)
	if pool.is_empty():
		return
	var spot: Vector3 = _LIQUIDS.spot_on(pool)
	var hue := _hue(pool)
	ring(spot, hue[0], randf_range(0.8, 1.9), 0.8)
	if String(pool["kind"]) != "oil":
		_throw(spot, hue[1], 4, 7.5, 0.35, Vector3.ZERO)


func _hue(pool: Dictionary) -> Array[Color]:
	var kind := String(pool["kind"])
	if _TINTS.has(kind):
		return [Color(String(_TINTS[kind][0])), Color(String(_TINTS[kind][1]))]
	return [pool["glow"], pool["shallow"]]


func _scatter(wide: float) -> Vector3:
	return Vector3(randf_range(-wide, wide), randf_range(-wide, wide), randf_range(-wide, wide))


func _look_under() -> void:
	var camera := get_viewport().get_camera_3d()
	var pool: Dictionary = {}
	if camera != null and not _LIQUIDS.pools.is_empty():
		pool = _LIQUIDS.pool_at(camera.global_position - Vector3.UP * 0.6)
	_veil.visible = not pool.is_empty() and String(pool["kind"]) == "water"
	if _veil.visible:
		_veil_paint.set_shader_parameter("surface", float(pool["y"]))
		for part: String in ["shallow", "deep", "glow"]:
			_veil_paint.set_shader_parameter(part, pool[part])
