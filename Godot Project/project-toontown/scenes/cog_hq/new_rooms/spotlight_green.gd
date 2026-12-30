extends "res://scenes/cog_hq/golf_room.gd"

## The Back Eight's own room: the last green on championship night, with a crowd of Cogs
## in the stands. Their spotlights sweep the grass, and a Toon caught in one is sent back.

const WAY_IN := Transform3D(Basis.IDENTITY, Vector3.ZERO)
const WAY_OUT := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -176.0))
const SPACE: Array = [[-44.0, -2.0, -176.0, 44.0, 50.0, 0.0]]
const HINT := "Stay out of the spotlights!"
const HELP := "%s turned off the spotlights!"
const HAZARD := true

const _CAUGHT := preload("res://assets/cog_hq/audio/CHQ_GOON_tractor_beam_alarmed.ogg")
const _CROWD := preload("res://assets/audio/sfx/KART_Applause_1.ogg")
const _CLICK := preload("res://assets/cog_hq/audio/CHQ_FACT_switch_pressed.ogg")

const _HALF := 44.0
const _FIELD := 25.0
const _HIGH := 50.0
const _BIG := 6.5
const _LAFF := 16
const _SPOT := Color(1.0, 0.95, 0.7)
const _RED := Color(1.0, 0.25, 0.2)


class Light:
	## Where the middle of its walk is, how far it goes each way, and the seconds it takes.
	var home := Vector3.ZERO
	var reach := Vector2.ZERO
	var the_round := 5.0
	var late := 0.0
	var lamp := Vector3.ZERO
	var pool: MeshInstance3D
	var beam: MeshInstance3D
	var red := 0.0
	var pool_paint: StandardMaterial3D
	var beam_paint: StandardMaterial3D


var _lights: Array[Light] = []
var _fans: Array[MeshInstance3D] = []
var _bright := 1.0
var _inside := 0.0


func _build() -> void:
	_lawn(Color(0.42, 0.48, 0.62), Color(1.3, 1.4, 1.5))
	_skin("night", _PICTURES + "night_sky.png", 60.0)
	_skin("stand", _PICTURES + "../courses/room_17_8.png", 12.0, Color(0.34, 0.33, 0.44))
	var long := WAY_OUT.origin.z
	_block("grass", Vector3(_HALF * 2.0, 2.0, -long + 2.0), Vector3(0.0, -1.0, long * 0.5))
	_hedges(_HALF, long, 18.0)
	_build_sky(long)
	for way: float in [-1.0, 1.0]:
		_build_stand(way)
	_build_sign()
	var greens: Array[Color] = [Color(0.95, 0.75, 0.2), Color(0.9, 0.3, 0.25), Color(0.35, 0.6, 0.95)]
	for index: int in 3:
		_hole(Vector3([-12.0, 13.0, 0.0][index], 0.0, [-46.0, -88.0, -130.0][index]), 7.5, greens[index], str(index + 6), Color(0.5, 0.56, 0.7))
	if version == 0:
		# One light crosses each of the first two rows, and two cross the others.
		_add_light(Vector3(0.0, 0.0, -36.0), Vector2(18.5, 0.0), 5.0, 0.0)
		_add_light(Vector3(0.0, 0.0, -60.0), Vector2(18.5, 0.0), 4.5, 1.0)
		for row: Array in [[-86.0, 6.0], [-112.0, 5.0], [-138.0, 6.0]]:
			for half: float in [0.0, 0.5]:
				_add_light(Vector3(0.0, 0.0, row[0]), Vector2(18.5, 0.0), row[1], half * float(row[1]))
	else:
		# Pairs that chase each other around the three greens, and one up and down the middle.
		for row: Array in [[-46.0, 7.2], [-90.0, -7.2], [-134.0, 6.0]]:
			for half: float in [0.0, 0.5]:
				_add_light(Vector3(0.0, 0.0, row[0]), Vector2(17.0, 13.0), row[1], half * absf(float(row[1])))
		_add_light(Vector3(0.0, 0.0, -90.0), Vector2(0.0, 58.0), 14.4, 0.0)


## Only the inside of it can be seen, so it is night in here and nowhere else.
func _build_sky(long: float) -> void:
	var deep := -long * 0.5
	var tall := (_HIGH - 18.0) * 0.5
	var up := Vector3.UP * tall
	for way: float in [-1.0, 1.0]:
		_quad("night", Vector3(way * _HALF, 18.0 + tall, long * 0.5), Vector3.BACK * deep, up, Vector3(-way, 0.0, 0.0))
	_quad("night", Vector3(0.0, 18.0 + tall, 0.0), Vector3.RIGHT * _HALF, up, Vector3.FORWARD)
	_quad("night", Vector3(0.0, 18.0 + tall, long), Vector3.RIGHT * _HALF, up, Vector3.BACK)
	_quad("night", Vector3(0.0, _HIGH, long * 0.5), Vector3.RIGHT * _HALF, Vector3.BACK * deep, Vector3.DOWN)


## Three steps of seats with the crowd standing on them.
func _build_stand(way: float) -> void:
	var from := -22.0
	var to := WAY_OUT.origin.z + 22.0
	var middle := (from + to) * 0.5
	var rail := plain(Color(0.86, 0.66, 0.2))
	for step: int in 3:
		var high := 5.0 + step * 4.0
		var x := way * (_FIELD + 5.0 + step * 5.0)
		_block("stand", Vector3(5.0, high, from - to), Vector3(x, high * 0.5, middle))
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load(_PICTURES + "cog_crowd.png") as Texture2D
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.uv1_scale = Vector3((from - to) / 28.0, 1.0, 1.0)
		paint.uv1_offset = Vector3(step * 0.37, 0.0, 0.0)
		var card := QuadMesh.new()
		card.size = Vector2(from - to, 7.0)
		var row := _piece(card, paint, Vector3(x, high + 3.4, middle))
		row.rotation.y = -way * PI * 0.5
		_fans.append(row)
	_box(Vector3(way * (_FIELD + 2.4), 5.6, middle), Vector3(0.4, 0.4, from - to), rail)
	for spot: int in 8:
		_box(Vector3(way * (_FIELD + 2.4), 2.8, lerpf(from - 0.3, to + 0.3, spot / 7.0)), Vector3(0.4, 5.6, 0.4), rail)


func _build_sign() -> void:
	var gold := plain(Color(0.86, 0.66, 0.2))
	var far := WAY_OUT.origin.z + 3.0
	_box(Vector3(0.0, 26.0, far), Vector3(41.0, 9.0, 0.6), gold)
	_box(Vector3(0.0, 26.0, far + 0.2), Vector3(39.4, 7.4, 0.6), plain(Color(0.13, 0.14, 0.3)))
	_words("CHAMPIONSHIP NIGHT", Vector3(0.0, 24.6, far + 0.6), 0.0, Vector2(35.0, 3.0), Color(1.0, 0.86, 0.4))
	for index: int in 14:
		_ball(Vector3((index - 6.5) * 3.0, 30.9, far + 0.4), 0.45, plain(Color(1.0, 0.9, 0.5), 1.0))


func _add_light(home: Vector3, reach: Vector2, the_round: float, late: float) -> void:
	var light := Light.new()
	light.home = home
	light.reach = reach
	light.the_round = the_round
	light.late = late
	var way := 1.0 if _lights.size() % 2 == 0 else -1.0
	light.lamp = Vector3(way * (_HALF - 3.0), 37.0, home.z)
	var steel := plain(Color(0.24, 0.25, 0.3))
	_box(light.lamp + Vector3(way * 1.4, -11.0, 0.0), Vector3(0.9, 22.0, 0.9), steel)
	_ball(light.lamp, 1.9, steel)
	_ball(light.lamp + Vector3(-way * 0.9, -0.9, 0.0), 1.3, plain(_SPOT, 1.0))
	light.pool_paint = _shine(0.75)
	light.pool_paint.albedo_texture = _round()
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * _BIG * 2.0
	light.pool = _piece(sheet, light.pool_paint, home + Vector3.UP * 0.14)
	light.beam_paint = _shine(0.13)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.9
	cone.bottom_radius = _BIG * 0.94
	cone.height = 1.0
	cone.radial_segments = 24
	cone.cap_top = false
	cone.cap_bottom = false
	light.beam = _piece(cone, light.beam_paint, home)
	_lights.append(light)


static func _shine(much: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(_SPOT, much)
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


static func _round() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.6), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	fade.offsets = PackedFloat32Array([0.0, 0.86, 0.95, 1.0])
	var picture := GradientTexture2D.new()
	picture.gradient = fade
	picture.width = 256
	picture.height = 256
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	return picture


func _where(light: Light) -> Vector3:
	var turn := TAU * fposmod((clock() + light.late) / light.the_round, 1.0)
	return light.home + Vector3(light.reach.x * sin(turn), 0.0, light.reach.y * cos(turn))


func _run(delta: float, toon: CharacterBody3D, free: bool) -> void:
	_bright = move_toward(_bright, 0.0 if safe else 1.0, delta * 1.5)
	for index: int in _fans.size():
		_fans[index].position.y = 5.0 + (index % 3) * 4.0 + 3.4 + absf(sin(clock() * 3.0 + index * 1.3)) * 0.5
	var caught := false
	for light: Light in _lights:
		var at := _where(light)
		light.pool.position = Vector3(at.x, 0.14, at.z)
		light.pool.visible = _bright > 0.0
		light.beam.visible = _bright > 0.0
		light.red = maxf(light.red - delta, 0.0)
		var color := _RED if light.red > 0.0 else _SPOT
		light.pool_paint.albedo_color = Color(color, 0.75 * _bright)
		light.beam_paint.albedo_color = Color(color, 0.13 * _bright)
		var line := light.lamp - at
		var up := line.normalized()
		var across := up.cross(Vector3.BACK).normalized()
		light.beam.transform = Transform3D(Basis(across, up * line.length(), across.cross(up)), (light.lamp + at) * 0.5)
		if toon == null or not free or safe:
			continue
		var spot := to_local(toon.global_position)
		if Vector2(spot.x - at.x, spot.z - at.z).length() > _BIG - 0.8:
			continue
		caught = true
		# A blink of light is let go.
		if _inside + delta > 0.12 and _hurt(_LAFF, "light", 2.0):
			light.red = 1.2
			_sound(_CAUGHT, spot, -2.0)
			_sound(_CROWD, Vector3(0.0, 10.0, spot.z), -6.0, 0.8)
			_say("You're in the spotlight!")
			_knock(Vector3(0.0, 0.0, 1.0), 16.0)
	_inside = _inside + delta if caught else 0.0


func shut(quiet: bool) -> void:
	super(quiet)
	if quiet:
		_bright = 0.0
	else:
		_sound(_CLICK, Vector3(0.0, 20.0, WAY_OUT.origin.z * 0.5), 2.0, 0.7)
