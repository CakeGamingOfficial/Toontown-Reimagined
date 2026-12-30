extends Node3D

## The weather in the Abominable Lawbot's court: snow that never stops falling, the cold snap that
## makes it fall harder, the air he breathes in, and the blizzard. It also draws the ice he puts
## around a Cog. The rules of the fight are in cold_snap.gd.
##
## It stands in the middle of the room. cog_building.gd tells it about the fight every frame, and
## gag_movie.gd calls the rest through the "snow_show" group.

const _SNAP := preload("res://scenes/battle/cold_snap.gd")
const _LAB := preload("res://scenes/battle/prototypes.gd")
const PROPS := "res://assets/buildings/boss/abominable_%s.glb"
const _WIND := "res://assets/audio/sfx/target_wind_fly_loop.ogg"

static var _soft: GradientTexture2D

var _falling: CPUParticles3D
var _hard: CPUParticles3D
var _snapped := false


func _ready() -> void:
	add_to_group("snow_show")
	_falling = _fall(150, 2.4)
	_hard = _fall(260, 6.5)
	_hard.emitting = false


func _fall(count: int, speed: float) -> CPUParticles3D:
	var snow := flakes(count, 0.2)
	snow.one_shot = false
	snow.lifetime = 27.0 / speed
	snow.preprocess = snow.lifetime if speed < 4.0 else 0.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(32.0, 0.5, 34.0)
	snow.direction = Vector3(0.25, -1.0, 0.1)
	snow.spread = 14.0
	snow.initial_velocity_min = speed * 0.85
	snow.initial_velocity_max = speed * 1.15
	snow.position.y = 26.0
	add_child(snow)
	snow.emitting = true
	return snow


func watch(fight: Dictionary) -> void:
	# While a movie plays, tell() changes this at the right moment.
	if String(fight.get("state", "")) != "movie":
		_set_snap(bool(_SNAP.judge(fight).get("snapped", false)))


## The part of a beat that happens in the room. It comes when the move lands.
func tell(beat: Dictionary) -> void:
	if String(beat.get("kind", "")) == "cold_snap":
		_set_snap(true)


## He is beaten, and so is the weather.
func calm() -> void:
	_set_snap(false)
	_falling.emitting = false


func _set_snap(on: bool) -> void:
	if on == _snapped:
		return
	_snapped = on
	_hard.emitting = on


## The snow around his face goes in through his mouth.
func breathe_in(mouth: Vector3) -> void:
	var air := flakes(140, 0.26)
	air.lifetime = 0.75
	air.one_shot = false
	air.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	air.emission_sphere_radius = 8.0
	air.initial_velocity_min = 0.0
	air.initial_velocity_max = 0.4
	air.radial_accel_min = -30.0
	air.radial_accel_max = -26.0
	add_child(air)
	air.global_position = mouth
	air.emitting = true
	_stop_after(air, 1.7)


## Snow and white clouds from him to the Toons, for as long as he has breath.
func blow(mouth: Vector3, toward: Vector3) -> void:
	var way := (toward - mouth).normalized()
	for clouds: bool in [false, true]:
		var gust := flakes(56 if clouds else 420, 5.0 if clouds else 0.34, 0.3 if clouds else 1.0)
		gust.one_shot = false
		gust.lifetime = 0.95
		gust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		gust.emission_sphere_radius = 1.0
		gust.direction = way
		gust.spread = 21.0
		gust.initial_velocity_min = 26.0
		gust.initial_velocity_max = 44.0
		add_child(gust)
		gust.global_position = mouth
		gust.emitting = true
		_stop_after(gust, 1.9)
	_play(_WIND)


## A puff of snow, for when his gavel comes down.
func puff(at: Vector3, count: int = 50) -> void:
	var burst := flakes(count, 0.34)
	burst.lifetime = 0.9
	burst.explosiveness = 0.95
	burst.direction = Vector3.UP
	burst.spread = 75.0
	burst.initial_velocity_min = 4.0
	burst.initial_velocity_max = 11.0
	burst.gravity = Vector3(0.0, -13.0, 0.0)
	add_child(burst)
	burst.global_position = at
	burst.emitting = true
	burst.finished.connect(burst.queue_free)


func _stop_after(particles: CPUParticles3D, seconds: float) -> void:
	var clock := particles.create_tween()
	clock.tween_interval(seconds)
	clock.tween_callback(func() -> void: particles.emitting = false)
	clock.tween_interval(particles.lifetime + 0.1)
	clock.tween_callback(particles.queue_free)


func _play(path: String) -> void:
	var stream := load(path) as AudioStream if ResourceLoader.exists(path) else null
	if stream == null:
		return
	var player := ToonAudio.effect_player()
	player.stream = stream
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


## White dots, for snow and for fog. Whoever asks for them says where they go.
static func flakes(count: int, size: float, clear := 1.0) -> CPUParticles3D:
	if _soft == null:
		var fade := Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		fade.add_point(0.45, Color(1.0, 1.0, 1.0, 0.9))
		_soft = GradientTexture2D.new()
		_soft.gradient = fade
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 32
		_soft.height = 32
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.albedo_texture = _soft
	paint.albedo_color = Color(0.94, 0.98, 1.0, clear)
	var card := QuadMesh.new()
	card.size = Vector2.ONE * size
	card.material = paint
	var snow := CPUParticles3D.new()
	snow.emitting = false
	snow.one_shot = true
	snow.amount = count
	snow.mesh = card
	snow.gravity = Vector3.ZERO
	snow.scale_amount_min = 0.6
	snow.scale_amount_max = 1.3
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return snow


# The ice around a Cog

## how is 0 for none, 1 for a whole block and 2 for one with a crack in it. The block is lower and
## clearer than the one of the Freeze Ray, so his face still shows.
static func armor(cog: Node3D, how: int, tall: float) -> void:
	if cog == null or int(cog.get_meta("ice_armor", 0)) == how:
		return
	cog.set_meta("ice_armor", how)
	var block := cog.get_node_or_null("IceArmor") as Node3D
	if how == 0:
		if block != null:
			_LAB.shatter(cog, block, tall)
		return
	if block == null:
		block = _LAB.shell(tall)
		block.name = "IceArmor"
		cog.add_child(block)
		block.scale = Vector3(1.0, 0.05, 1.0)
		var grow := block.create_tween()
		grow.tween_property(block, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for part: Node in block.get_children():
		var skin := (part as MeshInstance3D).material_override as ShaderMaterial
		skin.set_shader_parameter("cracked", 1.0 if how == 2 else 0.0)


static func take(host: Node, prop: String, size: float) -> Node3D:
	var held := (load(PROPS % prop) as PackedScene).instantiate() as Node3D
	host.add_child(held)
	held.scale = Vector3.ONE * size
	held.set_meta("size", size)
	held.visible = false
	if prop == "gavel":
		_seal(held, Vector3(1.04, 3.27, 0.0), Vector3(0.0, PI * 0.5, 0.0))
		_seal(held, Vector3(-1.04, 3.27, 0.0), Vector3(0.0, PI * 0.5, 0.0))
		_seal(held, Vector3(0.0, 3.82, 0.0), Vector3(PI * 0.5, 0.0, 0.0))
	return held


## A blue snowflake on each end of the gavel, and on the snow on top, which is plain white.
static func _seal(gavel: Node3D, at: Vector3, turn: Vector3) -> void:
	var seal := (load(PROPS % "flake") as PackedScene).instantiate() as Node3D
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("2f6fb0")
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for part: MeshInstance3D in seal.find_children("*", "MeshInstance3D", true, false):
		part.material_override = paint
	gavel.add_child(seal)
	seal.position = at
	seal.rotation = turn
	seal.scale = Vector3(0.52, 0.52, 0.6)
